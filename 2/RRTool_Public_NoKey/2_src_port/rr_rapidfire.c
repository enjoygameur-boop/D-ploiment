/* rr_rapidfire.c - Rapid fire: scale WeaponDescription.ShotCooldown.
 *
 * WeaponDescriptions has no instance, so the class is resolved through the
 * IL2CPP domain: il2cpp_domain_get, then il2cpp_domain_get_assemblies, then
 * each image type array, comparing names. No memory sweep.
 *
 * ShotCooldown is a long in 100 ns ticks at +0x20. One write per description
 * at activation, one at deactivation, none in between.
 *
 * Domain walk ported from rr_exp.c. No rr_exp symbol is reused.
 */

#include <windows.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <stdarg.h>
#include "rr_mem.h"
#include "rr_unity.h"
#include "rr_game.h"
#include "menu_bridge.h"
#include "robrun_offsets.h"
#include "rr_rapidfire.h"

#define RF_LOG        1
#define RF_LOGNAME    "rr_rapidfire.log"
#define RF_ARM_MS     20000
#define RF_RETRY_MS   5000
#define RF_MAX_W      64
#define RF_OFF_MIN    0x08u
#define RF_OFF_MAX    0x170u
#define RF_CD_LO      100LL
#define RF_CD_HI      4000000LL
#define RF_TICKS_MIN  600000000LL

static const char RF_NAME[] = "WeaponDescriptions";
#define RF_NAMELEN ((unsigned)sizeof(RF_NAME) - 1u)

typedef struct { uint64_t addr; long long orig; long long patched; int ok; } RF_W;
static RF_W g_w[RF_MAX_W];
static int  g_nw;
static int  g_dbg;

static volatile LONG g_started, g_enabled, g_ready;
static DWORD  g_arm, g_retry_at;
static uint64_t g_mod;

static void rflog(const char* fmt, ...) {
#if !RF_LOG
    return;
#endif
    char path[MAX_PATH], buf[512];
    FILE* f;
    va_list ap;
    if (!GetTempPathA(MAX_PATH, path)) return;
    strcat(path, RF_LOGNAME);
    f = fopen(path, "a");
    if (!f) return;
    va_start(ap, fmt);
    vsnprintf(buf, sizeof buf, fmt, ap);
    va_end(ap);
    fprintf(f, "%lu %s\n", GetTickCount(), buf);
    fclose(f);
}

static int rf_raw(uint64_t v) { return v >= 0x10000ull && v < 0x00007FFFFFFFFFFFull; }
static int rf_qw(uint64_t v)  { return rf_raw(v) && ((v & 7ull) == 0); }

static int rf_str(uint64_t a, char* out, int cap) {
    if (!a || cap < 2) return 0;
    out[0] = 0;
    if (!rr_read(a, out, (size_t)cap - 1)) return 0;
    out[cap - 1] = 0;
    return out[0] != 0;
}

static int rf_ascii(const char* s) {
    int i = 0;
    if (!s || !s[0]) return 0;
    for (; s[i] && i < 90; i++) {
        unsigned char c = (unsigned char)s[i];
        if (c < 32 || c > 126) return 0;
    }
    return i >= 3;
}

static int rf_export(uint64_t mod, const char* want, uint64_t* out) {
    uint8_t dos[0x40], oph[0x90], ed[40];
    int32_t lfanew = 0;
    uint32_t sig = 0, dd_off = 0, exp_rva = 0, exp_sz = 0;
    uint32_t nfunc = 0, nname = 0, fn_rva = 0, nm_rva = 0, ord_rva = 0, i;
    uint16_t optsz = 0, magic = 0;
    uint64_t nt;

    if (out) *out = 0;
    if (!rf_qw(mod) || !want || !out) return 0;
    if (!rr_read(mod, dos, sizeof dos)) return 0;
    memcpy(&lfanew, dos + 0x3C, 4);
    if (lfanew <= 0 || lfanew > 0x1000) return 0;
    nt = mod + (uint64_t)lfanew;
    if (!rr_read(nt, &sig, 4) || sig != 0x00004550u) return 0;
    if (!rr_read(nt + 0x14, &optsz, 2) || optsz < 0x70) return 0;
    if (!rr_read(nt + 24, oph, sizeof oph)) return 0;
    memcpy(&magic, oph, 2);
    dd_off = (magic == 0x20Bu) ? 0x70u : (magic == 0x10Bu ? 0x60u : 0u);
    if (!dd_off || dd_off + 8 > sizeof oph) return 0;
    memcpy(&exp_rva, oph + dd_off, 4);
    memcpy(&exp_sz, oph + dd_off + 4, 4);
    if (!exp_rva || exp_sz < 40) return 0;
    if (!rr_read(mod + exp_rva, ed, sizeof ed)) return 0;
    memcpy(&nfunc, ed + 20, 4);
    memcpy(&nname, ed + 24, 4);
    memcpy(&fn_rva, ed + 28, 4);
    memcpy(&nm_rva, ed + 32, 4);
    memcpy(&ord_rva, ed + 36, 4);
    if (!nfunc || !nname || !fn_rva || !nm_rva || !ord_rva) return 0;

    for (i = 0; i < nname; i++) {
        uint32_t rn = 0, rf = 0;
        uint16_t ord = 0;
        char nm[96];
        if (!rr_read(mod + nm_rva + (uint64_t)i * 4, &rn, 4) || !rn) continue;
        if (!rf_str(mod + rn, nm, sizeof nm)) continue;
        if (strcmp(nm, want)) continue;
        if (!rr_read(mod + ord_rva + (uint64_t)i * 2, &ord, 2)) return 0;
        if ((uint32_t)ord >= nfunc) return 0;
        if (!rr_read(mod + fn_rva + (uint64_t)ord * 4, &rf, 4) || !rf) return 0;
        if (rf >= exp_rva && rf < exp_rva + exp_sz) return 0;
        *out = mod + rf;
        return 1;
    }
    return 0;
}

/* Follow thunks, skip the prologue, resolve the first RIP-relative load. */
static uint64_t rf_domain_from(uint64_t fn) {
    uint8_t code[160];
    uint64_t cur = fn;
    int jumps = 0;

    for (;;) {
        int i;
        if (!rr_read(cur, code, sizeof code)) return 0;
        if (code[0] == 0xE9 || code[0] == 0xEB) {
            uint64_t t;
            if (jumps++ >= 8) return 0;
            if (code[0] == 0xE9) { int32_t r = 0; memcpy(&r, code + 1, 4); t = cur + 5ull + (int64_t)r; }
            else { int8_t r = 0; memcpy(&r, code + 1, 1); t = cur + 2ull + (int64_t)r; }
            cur = t;
            continue;
        }
        i = 0;
        for (;;) {
            if (i + 5 <= (int)sizeof code && code[i] == 0x48 && code[i + 1] == 0x89 && code[i + 2] == 0x5C && code[i + 3] == 0x24) { i += 5; continue; }
            if (i + 4 <= (int)sizeof code && code[i] == 0x48 && code[i + 1] == 0x83 && code[i + 2] == 0xEC) { i += 4; continue; }
            if (i + 2 <= (int)sizeof code && code[i] == 0x40 && code[i + 1] == 0x53) { i += 2; continue; }
            break;
        }
        for (; i + 7 <= (int)sizeof code; i++) {
            int32_t r = 0;
            uint64_t t, v;
            int m = (code[i] == 0x48 && code[i + 1] == 0x8B && (code[i + 2] == 0x05 || code[i + 2] == 0x0D)) ||
                    (code[i] == 0x48 && code[i + 1] == 0x8D && code[i + 2] == 0x05) ||
                    (code[i] == 0x4C && code[i + 1] == 0x8B && code[i + 2] == 0x05);
            if (!m) continue;
            memcpy(&r, code + i + 3, 4);
            t = cur + (uint64_t)i + 7ull + (int64_t)r;
            if (!rf_raw(t)) continue;
            v = rr_u64(t);
            if (!rf_qw(v)) continue;
            return v;
        }
        return 0;
    }
}

/* il2cpp_domain_get_assemblies returns a vector through a called helper: find
 * the call, then the RIP-relative LEA of the vector inside it. */
static uint64_t rf_vec_from(uint64_t fn) {
    uint8_t body[64], code[64];
    int32_t rel = 0;
    uint64_t tgt;
    int i;

    if (!rr_read(fn, body, sizeof body)) return 0;
    for (i = 0; i + 5 <= (int)sizeof body; i++) {
        if (body[i] != 0xE8) continue;
        memcpy(&rel, body + i + 1, 4);
        tgt = fn + (uint64_t)i + 5ull + (int64_t)rel;
        if (!rf_raw(tgt)) continue;
        if (!rr_read(tgt, code, sizeof code)) continue;
        {
            int j;
            for (j = 0; j + 7 <= (int)sizeof code; j++) {
                int32_t d = 0;
                uint64_t v;
                int m = (code[j] == 0x48 || code[j] == 0x4C) && (code[j + 1] == 0x8D || code[j + 1] == 0x8B) && code[j + 2] == 0x05;
                if (!m) continue;
                memcpy(&d, code + j + 3, 4);
                v = tgt + (uint64_t)j + 7ull + (int64_t)d;
                if (rf_raw(v)) return v;
            }
        }
    }
    return 0;
}

static int rf_vec(uint64_t vec, uint64_t* arr, uint32_t* cnt) {
    uint64_t p0, p1, first;
    *arr = 0;
    *cnt = 0;
    if (!rf_raw(vec)) return 0;
    p0 = rr_u64(vec);
    p1 = rr_u64(vec + 8);
    if (rf_qw(p0) && p1 > p0 && !((p1 - p0) & 7ull)) {
        uint64_t bytes = p1 - p0;
        uint32_t n = (uint32_t)(bytes / 8ull);
        if (n && n <= 4096 && rr_read(p0, &first, 8) && rf_qw(first)) { *arr = p0; *cnt = n; return 1; }
    }
    if (rf_qw(p0) && p1 > 0 && p1 <= 4096) { *arr = p0; *cnt = (uint32_t)p1; return 1; }
    return 0;
}

static int rf_klass_ok(uint64_t k) {
    uint64_t np;
    uint8_t c = 0;
    if (!rf_qw(k)) return 0;
    if (!rr_read(k + 0x10, &np, 8) || !rf_raw(np)) return 0;
    return rr_read(np, &c, 1) && c >= 32 && c <= 126;
}

static int rf_klass_like(uint64_t k, uint64_t img) {
    uint64_t i2, np;
    char c = 0;
    if (!rf_qw(k)) return 0;
    i2 = rr_u64(k);
    if (i2 != img) return 0;
    np = rr_u64(k + 0x10);
    if (!rf_raw(np)) return 0;
    return rr_read(np, &c, 1) && c >= 32 && c <= 126;
}

static uint64_t rf_image_from_asm(uint64_t ap) {
    static const uint32_t off[] = { 0x00, 0x08, 0x10, 0x18, 0x20, 0x28 };
    int i;
    for (i = 0; i < 6; i++) {
        uint64_t img = rr_u64(ap + off[i]);
        uint64_t n0, n1;
        char s[80];
        if (!rf_qw(img)) continue;
        n0 = rr_u64(img);
        n1 = rr_u64(img + 8);
        if (rf_raw(n0) && rf_str(n0, s, sizeof s) && rf_ascii(s)) return img;
        if (rf_raw(n1) && rf_str(n1, s, sizeof s) && rf_ascii(s)) return img;
    }
    return 0;
}

static uint64_t rf_class_in_image(uint64_t img) {
    static const uint32_t ptr_off[] = { 0x20,0x28,0x30,0x38,0x40,0x48,0x50,0x58,0x60,0x68,0x70,0x78,0x80,0x88,0x90 };
    static const uint32_t cnt_off[] = { 0x18,0x1C,0x20,0x24,0x28,0x2C,0x30,0x34,0x38,0x3C,0x40,0x44 };
    int p, c;

    if (!rf_qw(img)) return 0;
    for (p = 0; p < (int)(sizeof ptr_off / sizeof ptr_off[0]); p++) {
        uint64_t arr = rr_u64(img + ptr_off[p]);
        if (!rf_qw(arr)) continue;
        for (c = 0; c < (int)(sizeof cnt_off / sizeof cnt_off[0]); c++) {
            uint32_t n = rr_u32(img + cnt_off[c]);
            uint32_t i, lim, probe;
            int strong = 0;
            if (!n || n > 60000) continue;
            if (g_dbg < 40) {
                uint64_t k0 = rr_u64(arr);
                uint64_t q0 = rf_qw(k0) ? rr_u64(k0) : 0;
                char nm0[48];
                nm0[0] = 0;
                if (rf_raw(q0)) rf_str(q0, nm0, sizeof nm0);
                g_dbg++;
                rflog("RF_PROBE dbg img=%llx p=%X c=%X n=%u k0=%llx q0=%llx nm='%s'",
                      (unsigned long long)img, ptr_off[p], cnt_off[c], n,
                      (unsigned long long)k0, (unsigned long long)q0, nm0);
            }
            probe = n < 32 ? n : 32;
            for (i = 0; i < probe; i++) {
                uint64_t k = rr_u64(arr + (uint64_t)i * 8);
                uint64_t np;
                char nm[64];
                if (!rf_qw(k)) continue;
                if (rf_klass_like(k, img)) strong++;
                if (!rf_klass_ok(k)) continue;
                np = rr_u64(k + 0x10);
                if (!rf_str(np, nm, sizeof nm)) continue;
                if (strcmp(nm, RF_NAME)) continue;
                rflog("RF_PROBE class=%llx img=%llx %X/%X", (unsigned long long)k, (unsigned long long)img, ptr_off[p], cnt_off[c]);
                return k;
            }
            if (strong < 2) continue;
            lim = n > 32768 ? 32768 : n;
            for (i = probe; i < lim; i++) {
                uint64_t k = rr_u64(arr + (uint64_t)i * 8);
                uint64_t np;
                char nm[64];
                if (!rf_qw(k) || !rf_klass_like(k, img)) continue;
                np = rr_u64(k + 0x10);
                if (!rf_str(np, nm, sizeof nm)) continue;
                if (strcmp(nm, RF_NAME)) continue;
                rflog("RF_PROBE class=%llx img=%llx %X/%X", (unsigned long long)k, (unsigned long long)img, ptr_off[p], cnt_off[c]);
                return k;
            }
        }
    }
    return 0;
}

static uint64_t g_table;

/* il2cpp_image_get_class calls il2cpp_class_from_index, whose body loads the
 * global type table. Follow the call, then the RIP-relative load. */
static int rf_table(void) {
    uint8_t body[96], code[128];
    uint64_t fn = 0;
    int i, j;

    if (!rf_export(g_mod, "il2cpp_image_get_class", &fn) || !fn) { rflog("RF_PROBE export img absent"); return 0; }
    if (!rr_read(fn, body, sizeof body)) return 0;

    for (i = 0; i + 5 <= (int)sizeof body; i++) {
        int32_t rel = 0;
        uint64_t callee;
        if (body[i] != 0xE8) continue;
        memcpy(&rel, body + i + 1, 4);
        callee = fn + (uint64_t)i + 5ull + (int64_t)rel;
        if (!rf_raw(callee) || !rr_read(callee, code, sizeof code)) continue;
        for (j = 0; j + 7 <= (int)sizeof code; j++) {
            int32_t d = 0;
            int rip = (code[j] == 0x48 || code[j] == 0x4C) && (code[j + 1] == 0x8B || code[j + 1] == 0x8D) && code[j + 2] == 0x05;
            int abs = (code[j] == 0x8B || code[j] == 0x8D) && code[j + 1] == 0x04 && code[j + 2] == 0xC5;
            if (!rip && !abs) continue;
            memcpy(&d, code + j + 3, 4);
            if (rip) {
                uint64_t slot2 = callee + (uint64_t)j + 7ull + (int64_t)d;
                if (!rf_raw(slot2)) continue;
                g_table = rr_u64(slot2);
            } else {
                g_table = (uint64_t)(int64_t)d;
            }
            if (rf_qw(g_table)) { rflog("RF_PROBE table=%llx via %llx", (unsigned long long)g_table, (unsigned long long)callee); return 1; }
        }
    }
    for (j = 0; j + 7 <= (int)sizeof body; j++) {
        int32_t d = 0;
        uint64_t t2;
        if (!((body[j] == 0x8B || body[j] == 0x8D) && body[j + 1] == 0x04 && body[j + 2] == 0xC5)) continue;
        memcpy(&d, body + j + 3, 4);
        t2 = (uint64_t)(int64_t)d;
        if (!rf_qw(t2)) continue;
        g_table = t2;
        rflog("RF_PROBE table=%llx caller", (unsigned long long)t2);
        return 1;
    }
    rflog("RF_PROBE table absent");
    return 0;
}
static uint64_t rf_class_in_image2(uint64_t img) {
    static const uint32_t st_off[] = { 0x18, 0x20, 0x28 };
    static const uint32_t ct_off[] = { 0x1C, 0x24, 0x2C };
    int a;

    if (!g_table || !rf_qw(img)) return 0;
    for (a = 0; a < 3; a++) {
        uint32_t st = 0, ct = 0, i;
        rr_read(img + st_off[a], &st, 4);
        rr_read(img + ct_off[a], &ct, 4);
        if (!ct || ct > 60000 || st > 2000000u) continue;
        for (i = 0; i < ct; i++) {
            uint64_t k = rr_u64(g_table + (uint64_t)(st + i) * 8);
            uint64_t np;
            char nm[64];
            if (!rf_klass_like(k, img)) continue;
            np = rr_u64(k + 0x10);
            if (!rf_str(np, nm, sizeof nm)) continue;
            if (strcmp(nm, RF_NAME)) continue;
            rflog("RF_PROBE class=%llx img=%llx off=%X idx=%u", (unsigned long long)k, (unsigned long long)img, st_off[a], i);
            return k;
        }
    }
    return 0;
}

static uint64_t g_lit2[8];
static int g_nlit2;
static long g_left;

static int rf_cb_lit(uint64_t base, const uint8_t* p, unsigned len) {
    unsigned o;
    if (len < RF_NAMELEN) return 0;
    for (o = 0; o + RF_NAMELEN < len; o++) {
        if (memcmp(p + o, RF_NAME, RF_NAMELEN) || p[o + RF_NAMELEN]) continue;
        if (g_nlit2 < 8) g_lit2[g_nlit2++] = base + o;
        if (g_nlit2 >= 8) return 1;
    }
    return 0;
}

static int rf_cb_ptr(uint64_t base, const uint8_t* p, unsigned len) {
    unsigned o;
    int i;
    for (o = 0; o + 8 <= len; o += 8) {
        uint64_t v;
        memcpy(&v, p + o, 8);
        for (i = 0; i < g_nlit2; i++) {
            uint64_t cand, np;
            char cn[96];
            if (v != g_lit2[i] || base + o < 0x10) continue;
            cand = base + o - 0x10;
            if (!rr_read(cand + 0x10, &np, 8) || np != g_lit2[i]) continue;
            if (!rr_read(cand + 0x80, &np, 8) || !PL(np)) continue;
            cn[0] = 0;
            u_class_name(cand, cn, sizeof cn);
            if (strcmp(cn, RF_NAME)) continue;
            g_lit2[0] = cand;
            rflog("RF_PROBE class=%llx", (unsigned long long)cand);
            return 1;
        }
    }
    return 0;
}

static int rf_walk(int mode) {
    static uint8_t pool[0x4000];
    uint64_t addr = 0x10000ull;
    RR_REGION rg;

    while (addr < 0x7FFFFFFEFFFFull && g_left > 0) {
        uint64_t start, end, q;
        int want;
        if (!rr_query_region(addr, &rg) || !rg.size) { addr += 0x10000; continue; }
        start = rg.base < 0x10000 ? 0x10000 : rg.base;
        end = rg.base + rg.size;
        if (end > start + 0x4000000ull) end = start + 0x4000000ull;
        if (mode == 0)
            want = rg.state == 0x1000 && (rg.protect & 0xFF) && !(rg.protect & 0x100) &&
                   (rg.type == 0x20000 || rg.type == 0x40000 || rg.type == 0x1000000);
        else
            want = rg.state == 0x1000 && (rg.protect & 0xFF) && !(rg.protect & 0x100) && (rg.protect & 0xCC);
        if (want) {
            for (q = start; q < end && g_left > 0; q += sizeof pool) {
                unsigned sz = (unsigned)((end - q) < sizeof pool ? (end - q) : sizeof pool);
                g_left--;
                memset(pool, 0, sz);
                if (rr_read(q, pool, sz) && (mode ? rf_cb_ptr(q, pool, sz) : rf_cb_lit(q, pool, sz))) return 1;
            }
        }
        addr = (end > addr) ? end : addr + 0x10000;
    }
    return 0;
}

static uint64_t rf_from_player(void) {
    uint64_t p, wm, eq, ref, desc, del, tgt, cand[8];
    int i, c, nc = 0;

    p = rr_local_player();
    if (!PL(p)) return 0;
    wm = rr_u64(p + RR_OFF_CHAR_WEAPON);
    if (!PL(wm)) return 0;
    eq = rr_u64(wm + RR_OFF_WEAPON_ITEM);
    ref = PL(eq) ? rr_u64(eq + RR_OFF_WEAPON_ITEM) : 0;
    desc = PL(ref) ? rr_u64(ref + 0x18) : 0;
    if (!PL(desc)) return 0;
    del = rr_u64(desc + 0x50);
    if (!PL(del)) { rflog("RF_PROBE del absent"); return 0; }
    tgt = rr_u64(del + 0x20);
    if (!PL(tgt)) { rflog("RF_PROBE target absent"); return 0; }

    for (i = 0x10; i <= 0x200; i += 8) {
        uint64_t v = rr_u64(tgt + i);
        char cn[96];
        if (!PL(v)) continue;
        cn[0] = 0;
        u_class_name(u_klass(v), cn, sizeof cn);
        if (strstr(cn, "WeaponDescription")) {
            rflog("RF_PROBE wdesc=%llx cls=%llx", (unsigned long long)v, (unsigned long long)u_klass(v));
            return u_klass(v);
        }
        if (nc < 8 && (strstr(cn, "DisplayClass") || strstr(cn, "Enum"))) cand[nc++] = v;
    }
    rflog("RF_PROBE cand=%d", nc);
    for (c = 0; c < nc; c++) {
        for (i = 0x10; i <= 0x60; i += 8) {
            uint64_t v = rr_u64(cand[c] + i);
            char cn[96];
            if (!PL(v)) continue;
            cn[0] = 0;
            u_class_name(u_klass(v), cn, sizeof cn);
            if (!strstr(cn, "WeaponDescription")) continue;
            rflog("RF_PROBE wdesc2=%llx cls=%llx c=%d+%X", (unsigned long long)v, (unsigned long long)u_klass(v), c, i);
            return u_klass(v);
        }
    }
    rflog("RF_PROBE no wdesc");
    return 0;
}
static uint64_t rf_class(void) {
    uint64_t k;
    if (!g_mod) return 0;
    k = rf_from_player();
    if (k) return k;
    g_nlit2 = 0;
    g_left = 400000;
    if (!rf_walk(0)) { rflog("RF_PROBE literal absent"); return 0; }
    g_left = 60000;
    if (!rf_walk(1)) { rflog("RF_PROBE class absent"); return 0; }
    return g_lit2[0];
}
static uint64_t rf_statics(void) {
    uint64_t cls, blob;
    cls = rf_class();
    if (!cls) return 0;
    blob = rr_u64(cls + 0xB8);
    if (!PL(blob)) { rflog("RF_PROBE statics absent"); return 0; }
    rflog("RF_PROBE cls=%llx blob=%llx", (unsigned long long)cls, (unsigned long long)blob);
    return blob;
}

static void rf_collect(uint64_t blob) {
    unsigned off;
    int gain, ceil_rpm;
    long long floor_cd;

    g_nw = 0;
    gain = br_get()->exp_rapid_gain;
    if (gain < 0) gain = 0;
    if (gain > 60) gain = 60;
    ceil_rpm = br_get()->exp_rapid_rpm;
    if (ceil_rpm < 300) ceil_rpm = 300;
    if (ceil_rpm > 1200) ceil_rpm = 1200;
    floor_cd = RF_TICKS_MIN / ceil_rpm;
    rflog("RF_PROBE gain=%d ceil=%d floor=%lld", gain, ceil_rpm, floor_cd);

    for (off = RF_OFF_MIN; off <= RF_OFF_MAX && g_nw < RF_MAX_W; off += 8) {
        uint64_t o, cls;
        long long cd, patched;
        char cn[96] = {0};

        if (!rr_read(blob + off, &o, 8) || !o) continue;
        cls = u_klass(o);
        if (!cls) continue;
        u_class_name(cls, cn, sizeof cn);
        if (!strstr(cn, "WeaponDescription")) { rflog("RF_PROBE +%X skip '%s'", off, cn); continue; }
        if (!rr_read(o + 0x20, &cd, 8)) { rflog("RF_PROBE +%X unreadable", off); continue; }
        if (cd < RF_CD_LO || cd > RF_CD_HI) { rflog("RF_PROBE +%X cd out %lld", off, cd); continue; }

        patched = cd * 100LL / (100LL + (long long)gain);
        if (patched < floor_cd) patched = floor_cd;
        if (patched >= cd) { rflog("RF_PROBE +%X no gain", off); continue; }

        g_w[g_nw].addr = o + 0x20;
        g_w[g_nw].orig = cd;
        g_w[g_nw].patched = patched;
        g_w[g_nw].ok = 0;
        rflog("RF_PROBE slot[%d] +%X %llx %lld rpm=%.0f -> %lld rpm=%.0f",
              g_nw, off, (unsigned long long)(o + 0x20), cd,
              RF_TICKS_MIN / (double)cd, patched, RF_TICKS_MIN / (double)patched);
        g_nw++;
    }
    rflog("RF_PROBE collected=%d", g_nw);
}

static void rf_apply(void) {
    int i, done = 0;
    for (i = 0; i < g_nw; i++) {
        long long cur = 0, chk = 0;
        if (!rr_read(g_w[i].addr, &cur, 8)) { rflog("RF_PROBE w read fail"); continue; }
        if (cur == g_w[i].patched) { g_w[i].ok = 1; done++; continue; }
        if (cur != g_w[i].orig) { rflog("RF_PROBE w mismatch %llx", (unsigned long long)g_w[i].addr); continue; }
        if (!rr_write(g_w[i].addr, &g_w[i].patched, 8)) { rflog("RF_PROBE w refused"); continue; }
        if (!rr_read(g_w[i].addr, &chk, 8) || chk != g_w[i].patched) {
            rflog("RF_PROBE w verify fail");
            rr_write(g_w[i].addr, &g_w[i].orig, 8);
            continue;
        }
        g_w[i].ok = 1;
        done++;
    }
    rflog("RF_PROBE applied=%d/%d", done, g_nw);
}

static void rf_restore(void) {
    int i, done = 0;
    for (i = 0; i < g_nw; i++) {
        long long chk = 0;
        if (!g_w[i].ok) continue;
        if (!rr_write(g_w[i].addr, &g_w[i].orig, 8)) { rflog("RF_PROBE r fail"); continue; }
        if (!rr_read(g_w[i].addr, &chk, 8) || chk != g_w[i].orig) { rflog("RF_PROBE r verify fail"); continue; }
        g_w[i].ok = 0;
        done++;
    }
    rflog("RF_PROBE restored=%d", done);
    g_ready = 0;
    g_nw = 0;
}

static DWORD WINAPI rf_thread(void* unused) {
    (void)unused;
    rflog("RF_PROBE thread start v23");
    for (;;) {
        uint32_t sz = 0;
        DWORD now = GetTickCount();

        if (g_mod) {
            uint8_t probe;
            if (!rr_read(g_mod, &probe, 1)) { rflog("RF_PROBE game gone"); return 0; }
        }
        if (!g_enabled) {
            if (g_nw) rf_restore();
            Sleep(50);
            continue;
        }
        if (!g_ready) {
            uint64_t blob;
            if (!g_mod && (!rr_module("GameAssembly.dll", &g_mod, &sz) || !g_mod)) { Sleep(200); continue; }
            if (!g_arm || now < g_arm || now - g_retry_at < RF_RETRY_MS) { Sleep(50); continue; }
            g_retry_at = now;
            blob = rf_statics();
            if (!blob) continue;
            rf_collect(blob);
            if (!g_nw) continue;
            rf_apply();
            g_ready = 1;
            continue;
        }
        Sleep(500);
    }
}

void rf_tick(void) {
    LONG w = br_get()->exp_rapid_fire ? 1 : 0;
    if (!g_started && InterlockedExchange(&g_started, 1) == 0) {
        g_arm = GetTickCount() + RF_ARM_MS;
        CreateThread(NULL, 0, rf_thread, NULL, 0, NULL);
        rflog("RF_PROBE tick alive");
    }
    if (w != g_enabled) {
        rflog("RF_PROBE enabled=%ld", w);
        if (w) g_arm = GetTickCount() + 2000;
    }
    g_enabled = w;
}
