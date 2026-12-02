#!/usr/bin/env python3
"""xref.py - statischer Kreuzverweis-Leser fuer GameAssembly.dll.

Konvertiert RVA -> Dateioffset ueber die PE-Sektionstabelle, zerlegt .text mit
capstone (x86-64) und sucht eingehende Aufrufe (E8 rel32 und FF 15
[rip+disp32]) auf eine Ziel-RVA.

Aufruf:
    python xref.py <GameAssembly.dll> <dump.cs> <ziel-rva> [<ziel-rva> ...]

Ausgabe je Treffer: RVA des Aufrufers, umschliessende Methode (aus dump.cs),
Rohtext der Instruktion.

Kein Spielstart, kein Prozesszugriff: nur Dateiinhalt.
"""
import sys
import struct

try:
    import capstone
except ImportError:
    sys.exit("capstone fehlt: pip install capstone")


def sections(blob):
    e_lfanew = struct.unpack_from("<i", blob, 0x3C)[0]
    nsec = struct.unpack_from("<H", blob, e_lfanew + 6)[0]
    opt = struct.unpack_from("<H", blob, e_lfanew + 20)[0]
    base = e_lfanew + 24 + opt
    out = []
    for i in range(nsec):
        o = base + i * 40
        name = blob[o:o + 8].rstrip(b"\0").decode("latin-1")
        vsize, va, rsize, rptr = struct.unpack_from("<IIII", blob, o + 8)
        out.append((name, va, vsize, rptr, rsize))
    return out


def rva_to_off(secs, rva):
    for _, va, vsize, rptr, rsize in secs:
        if va <= rva < va + max(vsize, rsize):
            return rptr + (rva - va)
    return None


def off_to_rva(secs, off):
    for _, va, vsize, rptr, rsize in secs:
        if rptr <= off < rptr + rsize:
            return va + (off - rptr)
    return None


def load_methods(path):
    """(rva, name) sortiert, aus den '// RVA: 0x..'-Kommentaren von dump.cs."""
    out = []
    with open(path, "r", encoding="utf-8", errors="replace") as f:
        pending = None
        for line in f:
            s = line.strip()
            if s.startswith("// RVA: 0x"):
                try:
                    pending = int(s.split()[2], 16)
                except (IndexError, ValueError):
                    pending = None
                continue
            if pending is not None and "(" in s and ")" in s and not s.startswith("//"):
                out.append((pending, s[:110]))
                pending = None
    out.sort()
    return out


def enclosing(methods, rva):
    lo, hi = 0, len(methods)
    while lo < hi:
        mid = (lo + hi) // 2
        if methods[mid][0] <= rva:
            lo = mid + 1
        else:
            hi = mid
    if lo == 0:
        return None
    return methods[lo - 1]


def main():
    if len(sys.argv) < 4:
        sys.exit(__doc__)
    blob = open(sys.argv[1], "rb").read()
    methods = load_methods(sys.argv[2])
    targets = [int(x, 16) for x in sys.argv[3:]]
    secs = sections(blob)
    text = next((s for s in secs if s[0] == ".text"), None)
    if not text:
        sys.exit("keine .text-Sektion")
    _, va, _, rptr, rsize = text
    md = capstone.Cs(capstone.CS_ARCH_X86, capstone.CS_MODE_64)
    md.detail = True
    hits = 0
    for ins in md.disasm(blob[rptr:rptr + rsize], va):
        nxt = ins.address + ins.size
        for t in targets:
            if ins.mnemonic != "call":
                continue
            if ins.bytes[0] == 0xE8:
                dest = nxt + struct.unpack_from("<i", ins.bytes, 1)[0]
            elif ins.bytes[:2] == b"\xff\x15":
                disp = struct.unpack_from("<i", ins.bytes, 2)[0]
                slot = nxt + disp
                fo = rva_to_off(secs, slot)
                if fo is None:
                    continue
                tgt = struct.unpack_from("<Q", blob, fo)[0]
                # VA -> RVA (Imagebase aus dem Optional-Header)
                e_lfanew = struct.unpack_from("<i", blob, 0x3C)[0]
                ib = struct.unpack_from("<Q", blob, e_lfanew + 24 + 24)[0]
                dest = tgt - ib
            else:
                continue
            if dest != t:
                continue
            fn = enclosing(methods, ins.address)
            where = "0x%X %s" % (fn[0], fn[1]) if fn else "?"
            print("Ziel 0x%X <- 0x%X  %-46s  in %s  [%s]" % (
                t, ins.address, ins.mnemonic + " " + ins.op_str,
                where, ins.bytes.hex(" ")))
            hits += 1
    print("%d Treffer" % hits)


if __name__ == "__main__":
    main()
