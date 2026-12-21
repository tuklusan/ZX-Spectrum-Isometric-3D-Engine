/* Run the original Hungry Horace code headlessly for analysis.
 * Usage: orig_harness rom screen.scr code.bin frames out.ppm [keyscript] [memdump]
 * keyscript frames are 50Hz frames: "5-8:Q;60-100:P"
 * (keys: Q Z I P ANY T 1 3 4 8)
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <z80ex/z80ex.h>

static unsigned char mem[65536];
static unsigned char border = 7;
static long cur_frame = 0;
typedef struct { int from,to; unsigned char hi,mask; } Span;
static Span spans[64]; static int nspans=0;
static const struct { const char *name; unsigned char hi,mask; } KEYS[] = {
    {"Q",0xFB,1},{"Z",0xFE,2},{"I",0xDF,4},{"P",0xDF,1},
    {"ANY",0xFB,1},{"T",0xFB,16},{"1",0xF7,1},{"3",0xF7,4},{"4",0xF7,8},{"8",0xEF,4},{NULL,0,0}
};
static Z80EX_BYTE mread(Z80EX_CONTEXT*c,Z80EX_WORD a,int m1,void*u){(void)c;(void)m1;(void)u;return mem[a];}
static void mwrite(Z80EX_CONTEXT*c,Z80EX_WORD a,Z80EX_BYTE v,void*u){(void)c;(void)u;if(a>=0x4000)mem[a]=v;}
static Z80EX_BYTE pread(Z80EX_CONTEXT*c,Z80EX_WORD port,void*u){
    (void)c;(void)u;
    if((port&0xFF)!=0xFE)return 0xFF;
    unsigned char hi=port>>8,result=0xFF;
    for(int i=0;i<nspans;i++)
        if(cur_frame>=spans[i].from&&cur_frame<=spans[i].to&&(hi&(unsigned char)~spans[i].hi)==0)
            result&=~spans[i].mask;
    return result;
}
static void pwrite(Z80EX_CONTEXT*c,Z80EX_WORD port,Z80EX_BYTE v,void*u){(void)c;(void)u;if((port&0xFF)==0xFE)border=v&7;}
static Z80EX_BYTE intread(Z80EX_CONTEXT*c,void*u){(void)c;(void)u;return 0xFF;}

static void dump_ppm(const char*path){
    static const unsigned char pal[8][3]={{0,0,0},{0,0,205},{205,0,0},{205,0,205},{0,205,0},{0,205,205},{205,205,0},{205,205,205}};
    static const unsigned char palb[8][3]={{0,0,0},{0,0,255},{255,0,0},{255,0,255},{0,255,0},{0,255,255},{255,255,0},{255,255,255}};
    FILE*f=fopen(path,"wb");fprintf(f,"P6\n320 240\n255\n");
    for(int y=-24;y<216;y++)for(int x=-32;x<288;x++){
        const unsigned char*col;
        if(x<0||x>=256||y<0||y>=192)col=pal[border];
        else{
            int addr=0x4000|((y&0xC0)<<5)|((y&7)<<8)|((y&0x38)<<2)|(x>>3);
            int bit=(mem[addr]>>(7-(x&7)))&1;
            unsigned char at=mem[0x5800+(y>>3)*32+(x>>3)];
            int ink=at&7,paper=(at>>3)&7;
            if((at&0x80)&&(cur_frame&16)){int t=ink;ink=paper;paper=t;}
            col=(at&0x40)?palb[bit?ink:paper]:pal[bit?ink:paper];
        }
        fwrite(col,1,3,f);
    }
    fclose(f);
}
static int word(int a){return mem[a]|(mem[a+1]<<8);}
typedef struct{int trigger;int addr;int value;int is_word;int done;int by_loop;}Poke;
static Poke pokes[64];static int npokes=0;
static void parse_pokes(const char*spec,int by_loop){
 if(!spec)return;char*copy=strdup(spec),*tok=strtok(copy,";");
 while(tok&&npokes<64){unsigned trigger,addr,value;char suffix=0;
  if(sscanf(tok,"%x:%x=%x%c",&trigger,&addr,&value,&suffix)>=3)
   pokes[npokes++]=(Poke){(int)trigger,(int)addr,(int)value,suffix=='w',0,by_loop};
  tok=strtok(NULL,";");}
 free(copy);
}
static void apply_pokes(int trigger,int by_loop){
 for(int i=0;i<npokes;i++)if(!pokes[i].done&&pokes[i].by_loop==by_loop&&pokes[i].trigger==trigger){
  mem[pokes[i].addr]=pokes[i].value&255;
  if(pokes[i].is_word)mem[pokes[i].addr+1]=(pokes[i].value>>8)&255;
  pokes[i].done=1;
 }
}
static int longcmp(const void*a,const void*b){long x=*(long*)a,y=*(long*)b;return (x>y)-(x<y);}
typedef struct{char name[64];int addr;long t;}Sym;
static Sym syms[512];static int nsyms=0;
static int symcmp(const void*a,const void*b){return ((Sym*)a)->addr-((Sym*)b)->addr;}
static void load_syms(const char*path){FILE*f=fopen(path,"r");if(!f)return;char line[256],n[64];unsigned a;
 while(fgets(line,sizeof line,f)&&nsyms<512)if(sscanf(line,"%63s EQU %xH",n,&a)==2){strcpy(syms[nsyms].name,n);syms[nsyms].addr=a;syms[nsyms].t=0;nsyms++;}
 fclose(f);qsort(syms,nsyms,sizeof(Sym),symcmp);}
static void profile_add(int pc,long step){int lo=0,hi=nsyms-1,best=-1;while(lo<=hi){int m=(lo+hi)/2;if(syms[m].addr<=pc){best=m;lo=m+1;}else hi=m-1;}if(best>=0)syms[best].t+=step;}
static int sym_addr(const char*name){for(int i=0;i<nsyms;i++)if(!strcmp(syms[i].name,name))return syms[i].addr;return 0;}
int main(int argc,char**argv){
    if(argc<6){fprintf(stderr,"usage: orig_harness rom scr code frames ppm [keys] [memdump]\n");return 2;}
    FILE*f=fopen(argv[1],"rb");if(!f||fread(mem,1,16384,f)!=16384)return 2;fclose(f);
    f=fopen(argv[2],"rb");if(!f||fread(mem+0x4000,1,6912,f)!=6912)return 2;fclose(f);
    f=fopen(argv[3],"rb");if(!f)return 2;int n=fread(mem+0x5fb5,1,8267,f);fclose(f);
    long frames=atol(argv[4]);
    if(argc>6&&argv[6][0]){
        char*s=strdup(argv[6]),*tok=strtok(s,";");
        while(tok&&nspans<64){int a,b;char key[16];
            if(sscanf(tok,"%d-%d:%15s",&a,&b,key)==3)
                for(int i=0;KEYS[i].name;i++)if(!strcmp(key,KEYS[i].name))
                    spans[nspans++]=(Span){a,b,KEYS[i].hi,KEYS[i].mask};
            tok=strtok(NULL,";");
        }
    }
    if(getenv("SYMS"))load_syms(getenv("SYMS"));
    parse_pokes(getenv("POKE_PC"),0);
    parse_pokes(getenv("POKE_LOOP"),1);
    long stop_loops=getenv("STOP_LOOPS")?atol(getenv("STOP_LOOPS")):0;
    const char *renderer = getenv("RENDERER");
    if (renderer) {
        f = fopen(renderer, "rb");
        if (!f) return 2;
        int rn = fread(mem + 0x9b00, 1, 0x6500, f);
        fclose(f);
        printf("renderer %d bytes at 9b00\n", rn);
    }
    /* BASIC-ish system variables the loader/game rely on */
    mem[0x5c78]=0x34;mem[0x5c79]=0x12; /* FRAMES seed */
    Z80EX_CONTEXT*cpu=z80ex_create(mread,NULL,mwrite,NULL,pread,NULL,pwrite,NULL,intread,NULL);
    z80ex_set_reg(cpu,regPC,0x6000);
    z80ex_set_reg(cpu,regSP,0x5f00);
    z80ex_set_reg(cpu,regIY,0x5c3a);
    long t=0,next=69888,loops=0,pc_rom=0,pc_orig=0,pc_rend=0,pc_delay=0,pc_other=0,last_loop_t=0,loop_sum=0,loop_n=0,loop_min=1<<30,loop_max=0,game_sum=0,game_n=0;
    static long durations[100000];long ndurations=0;
    int prev_pc=0;
    while(cur_frame<frames){
        int pc=z80ex_get_reg(cpu,regPC);
        apply_pokes(pc,0);
        if(pc==0x6229&&prev_pc!=0x6229){
            loops++;
            if(last_loop_t){long d=t-last_loop_t;loop_sum+=d;loop_n++;if(d<loop_min)loop_min=d;if(d>loop_max)loop_max=d;if(d<200000){game_sum+=d;game_n++;if(ndurations<100000)durations[ndurations++]=d;}}
            last_loop_t=t;
            apply_pokes((int)loops,1);
            if(stop_loops&&loops>=stop_loops)break;
        }
        prev_pc=pc;
        int step=z80ex_step(cpu);
        if(pc<0x4000)pc_rom+=step;else if(pc>=0x9b00&&pc<0xb000)pc_rend+=step;
        else if(pc>=0x6000&&pc<0x8000)pc_orig+=step;else pc_other+=step;
        if(pc>=0x6b0c&&pc<0x6b12)pc_delay+=step;
        if(nsyms)profile_add(pc,step);
        t+=step;
        if(t>=next){cur_frame++;next+=69888;mem[0x5c78]++;if(!mem[0x5c78])mem[0x5c79]++;}
    }
    dump_ppm(argv[5]);
    if(argc>7){FILE*o=fopen(argv[7],"wb");fwrite(mem,1,65536,o);fclose(o);}
    printf("frames=%ld t=%ld pc=%04x loops=%ld loop_t avg=%ld min=%ld max=%ld border=%d\n",
        cur_frame,t,z80ex_get_reg(cpu,regPC),loops,loop_n?loop_sum/loop_n:0,loop_min,loop_max,border);
    printf("gameplay loops=%ld avg_t=%ld\n",game_n,game_n?game_sum/game_n:0);
    if(ndurations){qsort(durations,ndurations,sizeof(long),longcmp);
      printf("loop_t median=%ld p95=%ld gameplay_max=%ld\n",durations[ndurations/2],durations[(ndurations*95)/100],durations[ndurations-1]);}
    printf("play=%d park=%d speed=%d lives=%d score=%d hi=%d horace=%04x next=%04x dir=%d want=%d exitT=%d bell=%04x panic=%d lunchT=%d activeGuards=%d\n",
        mem[0x6b0b],mem[0x7c63],mem[0x7c62],mem[0x7c78],word(0x7c73),word(0x7c75),
        word(0x7c6b),word(0x7c6d),mem[0x7c70],mem[0x7c6f],mem[0x7c79],word(0x7cc4),word(0x6dae),word(0x7c65),mem[0x6b0a]);
    printf("vars move=%d guardSpeed=%d sound=%02x tkey=%d horaceAnim=%02x bellAnim=%02x threshold=%d\n",
        mem[0x7c61],mem[0x7c64],mem[0x7c69],mem[0x7c6a],mem[0x7c72],mem[0x7cc6],mem[0x7c77]);
    printf("pc_t rom=%ld orig=%ld renderer=%ld delay=%ld other=%ld\n",pc_rom,pc_orig,pc_rend,pc_delay,pc_other);
    printf("guard timers=%d,%d,%d,%d records:",word(0x6da6),word(0x6da8),word(0x6daa),word(0x6dac));
    int recs[4]={0x6de3,0x6e0e,0x6e39,0x6e64};
    for(int i=0;i<4;i++)printf(" [%04x dir%d next%04x stun%d]",word(recs[i]),mem[recs[i]+2],word(recs[i]+4),mem[recs[i]+6]);
    printf("\n");
    {int seen[256]={0};printf("real attrs:");for(int i=0;i<768;i++)seen[mem[0x5800+i]]=1;
     for(int i=0;i<256;i++)if(seen[i])printf(" %02x",i);printf(" border=%d\n",border);}
    if(renderer&&nsyms){int lunch=sym_addr("IsoLunchPos");
      printf("renderer lunch=%04x costUnits=%d objects:",lunch?word(lunch):0,sym_addr("IsoCostUnits")?word(sym_addr("IsoCostUnits")):0);
      for(int i=0;i<7;i++){int o=0xcf00+i*16;printf(" [%d vis%d type%d x%d y%d spr%04x attr%02x]",i,mem[o],mem[o+1],mem[o+2],mem[o+3],word(o+5),mem[o+7]);}
      printf("\n");}
    if(nsyms){for(int i=0;i<nsyms;i++)for(int j=i+1;j<nsyms;j++)if(syms[j].t>syms[i].t){Sym tmp=syms[i];syms[i]=syms[j];syms[j]=tmp;}
      printf("profile:\n");for(int i=0;i<nsyms&&i<25&&syms[i].t;i++)printf("  %-20s %ld\n",syms[i].name,syms[i].t);}
    (void)n;
    return 0;
}
