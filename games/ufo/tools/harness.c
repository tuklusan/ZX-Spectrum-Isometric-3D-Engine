/* Headless UFO harness (original and isometric port).
 *
 * Boots the 48K ROM, injects the tape's BASIC program as LOAD would,
 * traps LD-BYTES ($0556) to serve the remaining tape blocks, runs
 * with scripted keys, and counts main-loop iterations by entries to
 * the original key-read/player-move routine at $6276 (once per
 * player step in both versions).  Used by audit.py for paired
 * equivalence, timing and screenshots.
 *
 * Usage: harness rom tap frames out.ppm [keys] [memdump]
 *   keys: "from-to:KEY;..." in 50Hz frames, KEY in 6,7,8,9,0,SPACE
 * Env: STOPLOOPS=n, LOOPKEYS="from-to:KEY;..." (by loop count),
 *      SHOTS="loop@file.ppm;...", SHADOWPPM=file,
 *      POKE="loop:addr=value;..." (memory poke at loop entry),
 *      SEED=n (force FRAMES seed bytes at game entry $64CF, for
 *      deterministic paired runs; the original RNG reads them),
 *      PROFILE=1 (T-states per 256-byte page, dumped to
 *      stderr near STOPLOOPS), TRACEPC=1 (register trace to
 *      stderr each frame, PC/SP/loop line every 50 frames)
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <z80ex/z80ex.h>

static unsigned char mem[65536];
static unsigned char border = 7;
static long cur_frame = 0;

typedef struct { int from, to; unsigned char hi, mask; int byloop; } Span;
static long cur_loop = 0;
static Span spans[128];
static int nspans = 0;
static const struct { const char *name; unsigned char hi, mask; } KEYS[] = {
    {"6",0xEF,16},{"7",0xEF,8},{"8",0xEF,4},{"9",0xEF,2},
    {"0",0xEF,1},{"SPACE",0x7F,1},{NULL,0,0}
};

static Z80EX_BYTE mread(Z80EX_CONTEXT*c,Z80EX_WORD a,int m,void*u)
{ (void)c;(void)m;(void)u; return mem[a]; }
static void mwrite(Z80EX_CONTEXT*c,Z80EX_WORD a,Z80EX_BYTE v,void*u)
{ (void)c;(void)u; if (a >= 0x4000) mem[a] = v; }
static Z80EX_BYTE pread(Z80EX_CONTEXT*c,Z80EX_WORD p,void*u)
{
    (void)c;(void)u;
    if ((p & 0xFF) != 0xFE) return 0xFF;
    unsigned char hi = p >> 8, r = 0xFF;
    for (int i = 0; i < nspans; i++)
        if ((spans[i].byloop ? (cur_loop >= spans[i].from && cur_loop <= spans[i].to)
                             : (cur_frame >= spans[i].from && cur_frame <= spans[i].to)) &&
            (hi & ~spans[i].hi) == 0)
            r &= ~spans[i].mask;
    return r;
}
static void pwrite(Z80EX_CONTEXT*c,Z80EX_WORD p,Z80EX_BYTE v,void*u)
{ (void)c;(void)u; if ((p & 0xFF) == 0xFE) border = v & 7; }
static Z80EX_BYTE intread(Z80EX_CONTEXT*c,void*u)
{ (void)c;(void)u; return 0xFF; }

static unsigned char *tap;
static long taplen;
static int blkoff[64], blklen[64], nblk = 0, blkpos = 0;

static void dump_ppm(const char *path, int base)
{
    static const unsigned char pal[8][3] = {{0,0,0},{0,0,205},{205,0,0},
        {205,0,205},{0,205,0},{0,205,205},{205,205,0},{205,205,205}};
    static const unsigned char palb[8][3] = {{0,0,0},{0,0,255},{255,0,0},
        {255,0,255},{0,255,0},{0,255,255},{255,255,0},{255,255,255}};
    FILE *f = fopen(path, "wb");
    fprintf(f, "P6\n320 240\n255\n");
    for (int y = -24; y < 216; y++)
        for (int x = -32; x < 288; x++) {
            const unsigned char *col;
            if (x < 0 || x >= 256 || y < 0 || y >= 192) col = pal[border];
            else {
                int addr = base | ((y & 0xC0) << 5) | ((y & 7) << 8) |
                           ((y & 0x38) << 2) | (x >> 3);
                int bit = (mem[addr] >> (7 - (x & 7))) & 1;
                unsigned char at = mem[base + 0x1800 + (y >> 3) * 32 + (x >> 3)];
                int ink = at & 7, paper = (at >> 3) & 7;
                if ((at & 0x80) && (cur_frame & 16)) { int t = ink; ink = paper; paper = t; }
                col = (at & 0x40) ? palb[bit ? ink : paper] : pal[bit ? ink : paper];
            }
            fwrite(col, 1, 3, f);
        }
    fclose(f);
}

static int word(int a) { return mem[a] | (mem[a + 1] << 8); }

static double fpval(int a)
{
    if (mem[a] == 0 && mem[a + 1] == 0)
        return (short)(mem[a + 2] | (mem[a + 3] << 8));
    int exp = mem[a] - 128;
    unsigned long mant = ((unsigned long)(mem[a + 1] | 0x80) << 24) |
        ((unsigned long)mem[a + 2] << 16) | ((unsigned long)mem[a + 3] << 8) |
        mem[a + 4];
    double v = mant / 2147483648.0;
    while (exp > 0) { v *= 2; exp--; }
    while (exp < 0) { v /= 2; exp++; }
    if (mem[a + 1] & 0x80) v = -v;
    return v;
}

typedef struct { long loop; int addr, value, done; } Poke;
static Poke pokes[64];
static int npokes = 0;

static int longcmp(const void *a, const void *b)
{ long x = *(long *)a, y = *(long *)b; return (x > y) - (x < y); }

int main(int argc, char **argv)
{
    if (argc < 5) {
        fprintf(stderr, "usage: harness rom tap frames ppm [keys] [memdump]\n");
        return 2;
    }
    FILE *f = fopen(argv[1], "rb");
    if (!f || fread(mem, 1, 16384, f) != 16384) return 2;
    fclose(f);
    f = fopen(argv[2], "rb");
    if (!f) return 2;
    fseek(f, 0, SEEK_END); taplen = ftell(f); fseek(f, 0, SEEK_SET);
    tap = malloc(taplen);
    if (fread(tap, 1, taplen, f) != (size_t)taplen) return 2;
    fclose(f);
    long off = 0;
    while (off < taplen && nblk < 64) {
        int l = tap[off] | (tap[off + 1] << 8);
        blkoff[nblk] = off + 2; blklen[nblk] = l; nblk++;
        off += 2 + l;
    }
    long frames = atol(argv[3]);
    if (argc > 5 && argv[5][0]) {
        char *s = strdup(argv[5]), *tok = strtok(s, ";");
        while (tok && nspans < 128) {
            int a, b; char key[16];
            if (sscanf(tok, "%d-%d:%15s", &a, &b, key) == 3)
                for (int i = 0; KEYS[i].name; i++)
                    if (!strcmp(key, KEYS[i].name))
                        spans[nspans++] = (Span){a, b, KEYS[i].hi, KEYS[i].mask, 0};
            tok = strtok(NULL, ";");
        }
    }
    if (getenv("LOOPKEYS")) {
        char *s = strdup(getenv("LOOPKEYS")), *tok = strtok(s, ";");
        while (tok && nspans < 128) {
            int a, b; char key[16];
            if (sscanf(tok, "%d-%d:%15s", &a, &b, key) == 3)
                for (int i = 0; KEYS[i].name; i++)
                    if (!strcmp(key, KEYS[i].name))
                        spans[nspans++] = (Span){a, b, KEYS[i].hi, KEYS[i].mask, 1};
            tok = strtok(NULL, ";");
        }
    }
    long stoploops = getenv("STOPLOOPS") ? atol(getenv("STOPLOOPS")) : 0;
    typedef struct { long loop; char path[256]; int done; } Shot;
    Shot shots[32]; int nshots = 0;
    if (getenv("SHOTS")) {
        char *s = strdup(getenv("SHOTS")), *tok = strtok(s, ";");
        while (tok && nshots < 32) {
            char *p = strchr(tok, '@');
            if (p) {
                *p = 0;
                shots[nshots].loop = atol(tok);
                strncpy(shots[nshots].path, p + 1, 255);
                shots[nshots].done = 0;
                nshots++;
            }
            tok = strtok(NULL, ";");
        }
    }
    if (getenv("POKE")) {
        char *s = strdup(getenv("POKE")), *tok = strtok(s, ";");
        while (tok && npokes < 64) {
            long loop; int addr, value;
            if (sscanf(tok, "%ld:%i=%i", &loop, &addr, &value) == 3) {
                pokes[npokes].loop = loop;
                pokes[npokes].addr = addr;
                pokes[npokes].value = value;
                pokes[npokes].done = 0;
                npokes++;
            }
            tok = strtok(NULL, ";");
        }
    }
    long seed = getenv("SEED") ? atol(getenv("SEED")) : -1;
    int seeded = 0;

    Z80EX_CONTEXT *cpu = z80ex_create(mread, NULL, mwrite, NULL,
                                      pread, NULL, pwrite, NULL,
                                      intread, NULL);
    z80ex_set_reg(cpu, regPC, 0);
    long t = 0, next = 69888, loops = 0, lastloop = 0;
    static long dur[200000];
    long ndur = 0;
    int injected = 0, nerr = 0;
    blkpos = 2;

    while (cur_frame < frames) {
        int pc = z80ex_get_reg(cpu, regPC);
        if (!injected && word(0x5C53) == 23755 && word(0x5CB2) > 0x8000 &&
            word(0x5C51) != 0 && pc >= 0x0F00 && pc < 0x1300 && t > 7000000) {
            int prog = word(0x5C53);
            int autostart = tap[blkoff[0] + 1 + 13] | (tap[blkoff[0] + 1 + 14] << 8);
            int hdr_p2 = tap[blkoff[0] + 1 + 15] | (tap[blkoff[0] + 1 + 16] << 8);
            int datalen = blklen[1] - 2;
            memcpy(mem + prog, tap + blkoff[1] + 1, datalen);
            int vars = prog + hdr_p2;
            mem[0x5C4B] = vars & 255; mem[0x5C4C] = vars >> 8;
            int eline = prog + datalen + 1;
            mem[0x5C59] = eline & 255; mem[0x5C5A] = eline >> 8;
            mem[eline - 1] = 0x80; mem[eline] = 0x0D;
            int w = eline + 1;
            for (int i = 0; i < 4; i++) {
                mem[0x5C61 + i * 2] = w & 255;
                mem[0x5C62 + i * 2] = w >> 8;
            }
            mem[0x5C3B] |= 0x80;          /* FLAGS: executing */
            mem[0x5C3A] = 0xFF;           /* ERR_NR */
            mem[0x5C42] = autostart & 255;
            mem[0x5C43] = autostart >> 8;
            mem[0x5C44] = 0;              /* NSPPC */
            int sp = word(0x5CB2) - 2;
            mem[sp] = 0x76; mem[sp + 1] = 0x1B;
            z80ex_set_reg(cpu, regSP, sp);
            z80ex_set_reg(cpu, regIY, 0x5C3A);
            z80ex_set_reg(cpu, regPC, 0x1B7D);
            injected = 1;
            printf("injected autostart=%d datalen=%d proglen=%d frame=%ld\n",
                   autostart, datalen, hdr_p2, cur_frame);
            continue;
        }
        if (pc == 0x0556) {               /* LD-BYTES trap */
            int ix = z80ex_get_reg(cpu, regIX);
            int de = z80ex_get_reg(cpu, regDE);
            if (blkpos < nblk) {
                int bl = blklen[blkpos];
                int copy = de < bl - 2 ? de : bl - 2;
                memcpy(mem + ix, tap + blkoff[blkpos] + 1, copy);
                printf("tape blk%d len=%d -> %04x frame=%ld\n",
                       blkpos, bl, ix, cur_frame);
                blkpos++;
                z80ex_set_reg(cpu, regAF,
                              (z80ex_get_reg(cpu, regAF) & 0xFF00) | 0x01);
            } else {
                z80ex_set_reg(cpu, regAF, z80ex_get_reg(cpu, regAF) & 0xFF00);
                printf("tape EOF trap\n");
            }
            int sp = z80ex_get_reg(cpu, regSP);
            int ret = word(sp);
            z80ex_set_reg(cpu, regSP, sp + 2);
            z80ex_set_reg(cpu, regPC, ret);
            continue;
        }
        if (pc == 0x6276) {                /* key read / player move */
            loops++; cur_loop = loops;
            if (lastloop && ndur < 200000) dur[ndur++] = t - lastloop;
            lastloop = t;
            for (int i = 0; i < npokes; i++)
                if (!pokes[i].done && loops >= pokes[i].loop) {
                    mem[pokes[i].addr] = pokes[i].value;
                    printf("poke loop %ld %04x=%02x\n", loops,
                           pokes[i].addr, pokes[i].value);
                    pokes[i].done = 1;
                }
            for (int i = 0; i < nshots; i++)
                if (!shots[i].done && loops >= shots[i].loop) {
                    dump_ppm(shots[i].path, 0x4000);
                    shots[i].done = 1;
                    printf("shot loop %ld %s frame %ld\n",
                           loops, shots[i].path, cur_frame);
                }
            if (stoploops && loops >= stoploops) break;
        }
        if (seed >= 0 && !seeded && pc == 0x64CF) {
            mem[0x5C78] = seed & 0xFF;
            mem[0x5C79] = (seed >> 8) & 0xFF;
            seeded = 1;
            printf("seed forced %ld frame=%ld\n", seed, cur_frame);
        }
        if (injected && pc == 8 && nerr++ < 5)
            fprintf(stderr, "RST8 err=%02x PPC=%d frame=%ld\n",
                    mem[word(z80ex_get_reg(cpu, regSP))],
                    word(0x5C45), cur_frame);
        int step = z80ex_step(cpu);
        t += step;
        if (getenv("PROFILE")) { static long prof[256]; prof[pc >> 8] += step;
            if (cur_frame > 0 && (t % 100000000L) < step) {} 
            if (stoploops && loops >= stoploops - 1 && pc == 0x6276) {
                for (int i = 0; i < 256; i++) if (prof[i] > 200000)
                    fprintf(stderr, "prof %02x00 %ld\n", i, prof[i]);
            }
        }
        if (t >= next) {
            cur_frame++;
            if (getenv("TRACEPC") && cur_frame % 50 == 0)
                fprintf(stderr, "frame %ld pc %04x sp %04x loops %ld\n",
                        cur_frame, pc, z80ex_get_reg(cpu, regSP), loops); if (getenv("TRACEPC")) fprintf(stderr, "  hl %04x bc %04x de %04x ix %04x\n", z80ex_get_reg(cpu, regHL), z80ex_get_reg(cpu, regBC), z80ex_get_reg(cpu, regDE), z80ex_get_reg(cpu, regIX));
            next += 69888;
            z80ex_int(cpu);
        }
    }
    printf("frames=%ld t=%ld pc=%04x loops=%ld border=%d blkpos=%d\n",
           cur_frame, t, z80ex_get_reg(cpu, regPC), loops, border, blkpos);
    if (ndur) {
        qsort(dur, ndur, sizeof(long), longcmp);
        long sum = 0;
        for (long i = 0; i < ndur; i++) sum += dur[i];
        printf("loop_t n=%ld median=%ld mean=%ld p95=%ld min=%ld max=%ld "
               "fps_median=%.2f\n",
               ndur, dur[ndur / 2], sum / ndur, dur[ndur * 95 / 100],
               dur[0], dur[ndur - 1], 3494400.0 / dur[ndur / 2]);
    }
    printf("state hi=%d score=%d player=%d,%d lives=%d time=%d "
           "energy=%d,%d echar=%02x count=%d level=%d flags=%02x dead=%d\n",
           word(0x5B00), word(0x5B02), mem[0x5B04], mem[0x5B05],
           mem[0x5B06], mem[0x5B07], mem[0x5B08], mem[0x5B09],
           mem[0x5C81], mem[0x5B0A], mem[0x5C82], mem[0x5CB0],
           mem[0x5CB1]);
    printf("aliens:");
    for (int i = 0; i < 10; i++)
        printf(" %d,%d", mem[0x5B0B + i * 2], mem[0x5B0C + i * 2]);
    printf("\n");
    {
        int seen[256] = {0};
        printf("real attrs:");
        for (int i = 0; i < 768; i++) seen[mem[0x5800 + i]] = 1;
        for (int i = 0; i < 256; i++) if (seen[i]) printf(" %02x", i);
        printf("\nshadow attrs:");
        memset(seen, 0, sizeof(seen));
        for (int i = 0; i < 768; i++) seen[mem[0x9800 + i]] = 1;
        for (int i = 0; i < 256; i++) if (seen[i]) printf(" %02x", i);
        printf("\n");
    }
    dump_ppm(argv[4], 0x4000);
    if (getenv("SHADOWPPM")) dump_ppm(getenv("SHADOWPPM"), 0x8000);
    if (argc > 6) {
        FILE *o = fopen(argv[6], "wb");
        fwrite(mem, 1, 65536, o);
        fclose(o);
    }
    return 0;
}
