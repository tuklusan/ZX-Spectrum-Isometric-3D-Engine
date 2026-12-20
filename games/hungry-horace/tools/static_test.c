#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <z80ex/z80ex.h>
static unsigned char mem[65536];
static Z80EX_BYTE mread(Z80EX_CONTEXT*c,Z80EX_WORD a,int m1,void*u){(void)c;(void)m1;(void)u;return mem[a];}
static void mwrite(Z80EX_CONTEXT*c,Z80EX_WORD a,Z80EX_BYTE v,void*u){(void)c;(void)u;if(a>=0x4000)mem[a]=v;}
static Z80EX_BYTE pread(Z80EX_CONTEXT*c,Z80EX_WORD p,void*u){(void)c;(void)p;(void)u;return 0xFF;}
static void pwrite(Z80EX_CONTEXT*c,Z80EX_WORD p,Z80EX_BYTE v,void*u){(void)c;(void)p;(void)v;(void)u;}
static Z80EX_BYTE intread(Z80EX_CONTEXT*c,void*u){(void)c;(void)u;return 0xFF;}
int main(int argc,char**argv){
    FILE*f=fopen(argv[1],"rb");fread(mem,1,16384,f);fclose(f);
    f=fopen(argv[2],"rb");fread(mem+0x5fb5,1,8267,f);fclose(f);
    f=fopen(argv[3],"rb");fread(mem+0x9b00,1,0x6500,f);fclose(f);
    int park=atoi(argv[4]);
    int ptrs[4]={0x72f7,0x6ff7,0x75f7,0x78f7};
    /* stub at 0x5f00: LD HL,park; LD DE,8000; LD BC,768; CALL IsoParkDraw; HALT */
    unsigned char stub[]={0x21,0,0,0x11,0x00,0x80,0x01,0x00,0x03,0xCD,0x14,0x9B,0x76};
    stub[1]=ptrs[park]&0xFF;stub[2]=ptrs[park]>>8;
    memcpy(mem+0x5f00,stub,sizeof stub);
    Z80EX_CONTEXT*cpu=z80ex_create(mread,NULL,mwrite,NULL,pread,NULL,pwrite,NULL,intread,NULL);
    z80ex_set_reg(cpu,regPC,0x5f00);z80ex_set_reg(cpu,regSP,0x5ef0);
    long t=0;int pc=0;long c_cell=0,c_pat=0,c_row0=0,c_row4=0,c_wall=0;
    while(t<10000000){pc=z80ex_get_reg(cpu,regPC);if(pc==0x5f0c)break;
 if(pc==0xa4f4)c_cell++; if(pc==0xa609)c_pat++; if(pc==0xa62e)c_row0++; if(pc==0xa64b)c_row4++;
 if(getenv("TRACE")&&(pc==0xa62e||pc==0xa64b))printf("row pc=%04x ix=%04x hl=%04x pat=%02x %02x dest=%02x %02x %02x\n",pc,z80ex_get_reg(cpu,regIX),z80ex_get_reg(cpu,regHL),mem[z80ex_get_reg(cpu,regHL)],mem[z80ex_get_reg(cpu,regHL)+1],mem[z80ex_get_reg(cpu,regIX)],mem[z80ex_get_reg(cpu,regIX)+1],mem[z80ex_get_reg(cpu,regIX)+2]);
 t+=z80ex_step(cpu);}
    printf("static park %d t=%ld pc=%04x cells=%ld patterns=%ld rows0=%ld rows4=%ld\n",park+1,t,pc,c_cell,c_pat,c_row0,c_row4);
    f=fopen(argv[5],"wb");fwrite(mem,1,65536,f);fclose(f);
    return 0;
}
