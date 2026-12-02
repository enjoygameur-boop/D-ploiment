
using System;
using System.IO;
using System.Collections.Generic;
using System.Globalization;

public class Scan {
    static byte[] b;
    static long ib, tva, trptr, trend;
    static long[] mrva;
    static string[] mname;

    public static string Run(string dll, string dump, string mode, string targets, string patterns) {
        b = File.ReadAllBytes(dll);
        int e = BitConverter.ToInt32(b, 0x3C);
        ib = (long)BitConverter.ToUInt64(b, e + 24 + 24);
        int idx = TextSection();
        if (idx < 0) return "no .text";
        tva = SecVa(idx); trptr = SecPtr(idx); trend = trptr + SecRaw(idx);
        LoadMethods(dump);
        var sb = new System.Text.StringBuilder();
        return mode == "xref" ? Xref(targets, sb) : Pat(patterns, sb);
    }

    static int e_() { return BitConverter.ToInt32(b, 0x3C); }
    static int n_() { return BitConverter.ToUInt16(b, e_() + 6); }
    static int st_() { return e_() + 24 + BitConverter.ToUInt16(b, e_() + 20); }
    static long SecVa(int i) { return BitConverter.ToUInt32(b, st_() + i * 40 + 12); }
    static long SecVs(int i) { return BitConverter.ToUInt32(b, st_() + i * 40 + 8); }
    static long SecPtr(int i) { return BitConverter.ToUInt32(b, st_() + i * 40 + 20); }
    static long SecRaw(int i) { return BitConverter.ToUInt32(b, st_() + i * 40 + 16); }

    static int TextSection() {
        for (int i = 0; i < n_(); i++) {
            string nm = System.Text.Encoding.ASCII.GetString(b, st_() + i * 40, 8).TrimEnd('\0');
            if (nm == ".text") return i;
        }
        return -1;
    }

    static long Rva2Off(long rva) {
        for (int i = 0; i < n_(); i++) {
            long v = SecVa(i), vz = SecVs(i), r = SecPtr(i), rz = SecRaw(i);
            if (rva >= v && rva < v + Math.Max(vz, rz)) return r + (rva - v);
        }
        return -1;
    }

    static void LoadMethods(string dump) {
        var rl = new List<long>(); var nl = new List<string>();
        string pend = null;
        foreach (var line in File.ReadLines(dump)) {
            var s = line.Trim();
            if (s.StartsWith("// RVA: 0x")) { pend = s.Split(' ')[2]; continue; }
            if (pend != null && s.Contains("(") && s.Contains(")") && !s.StartsWith("//")) {
                long v;
                if (long.TryParse(pend.Substring(2), NumberStyles.HexNumber, null, out v)) { rl.Add(v); nl.Add(s); }
                pend = null;
            }
        }
        mrva = rl.ToArray(); mname = nl.ToArray();
        Array.Sort(mrva, mname);
    }

    static string Encl(long rva) {
        int lo = 0, hi = mrva.Length;
        while (lo < hi) { int m = (lo + hi) / 2; if (mrva[m] <= rva) lo = m + 1; else hi = m; }
        if (lo == 0) return "?";
        return "0x" + mrva[lo - 1].ToString("X") + " " + mname[lo - 1];
    }

    static string Xref(string targets, System.Text.StringBuilder sb) {
        var tl = new List<long>();
        foreach (var t in targets.Split(',')) if (t.Length > 2) tl.Add(long.Parse(t.Substring(2), NumberStyles.HexNumber, CultureInfo.InvariantCulture));
        int hits = 0, seen = 0;
        sb.AppendLine("dbg targets=" + tl.Count + " methodes=" + mrva.Length + " begin=0x" + trptr.ToString("X") + " end=0x" + trend.ToString("X") + " tva=0x" + tva.ToString("X"));
        for (long off = trptr; off < trend - 6; off++) {
            if (b[off] == 0xE8) seen++;
            long caller = tva + (off - trptr);
            long dest = -1; int len = 0;
            if (b[off] == 0xE8) { dest = caller + 5 + BitConverter.ToInt32(b, (int)off + 1); len = 5; }
            else if (b[off] == 0xE9) { dest = caller + 5 + BitConverter.ToInt32(b, (int)off + 1); len = 5; }
            else if (b[off] == 0xFF && b[off + 1] == 0x15) {
                long sl = caller + 6 + BitConverter.ToInt32(b, (int)off + 2);
                long fo = Rva2Off(sl);
                if (fo < 0) continue;
                dest = (long)(BitConverter.ToUInt64(b, (int)fo) - (ulong)ib); len = 6;
            } else continue;
            if (!tl.Contains(dest)) continue;
            var by = new System.Text.StringBuilder();
            for (int k = 0; k < len; k++) by.Append(b[off + k].ToString("X2") + " ");
            sb.AppendLine("cible 0x" + dest.ToString("X") + " <- 0x" + caller.ToString("X") + "  " + by + " dans " + Encl(caller));
            hits++;
        }
        sb.AppendLine(hits + " hit(s) / " + seen + " E8");
        return sb.ToString();
    }

    static string Pat(string patterns, System.Text.StringBuilder sb) {
        var pl = new List<byte[]>();
        foreach (var p in patterns.Split(';')) {
            var parts = p.Trim().Split(' ');
            var arr = new byte[parts.Length];
            for (int i = 0; i < parts.Length; i++) arr[i] = byte.Parse(parts[i], NumberStyles.HexNumber);
            pl.Add(arr);
        }
        int hits = 0;
        for (long off = trptr; off < trend; off++) {
            foreach (var p in pl) {
                bool ok = true;
                for (int k = 0; k < p.Length; k++) if (b[off + k] != p[k]) { ok = false; break; }
                if (!ok) continue;
                long rva = tva + (off - trptr);
                var by = new System.Text.StringBuilder();
                for (int k = 0; k < p.Length; k++) by.Append(b[off + k].ToString("X2") + " ");
                sb.AppendLine("0x" + rva.ToString("X") + "  " + by + " dans " + Encl(rva));
                hits++;
                break;
            }
        }
        sb.AppendLine(hits + " hit(s)");
        return sb.ToString();
    }
}
