$src = @'
using System;
using System.IO;
using System.Collections.Generic;

public class PeScan {
    public static string Run(string path) {
        byte[] b = File.ReadAllBytes(path);
        var sb = new System.Text.StringBuilder();
        int lfanew = BitConverter.ToInt32(b, 0x3C);
        int nsec = BitConverter.ToInt16(b, lfanew + 6);
        int optSize = BitConverter.ToInt16(b, lfanew + 20);
        int secTab = lfanew + 24 + optSize;
        List<long[]> secs = new List<long[]>();
        for (int i = 0; i < nsec; i++) {
            int o = secTab + i * 40;
            string name = System.Text.Encoding.ASCII.GetString(b, o, 8).TrimEnd('\0');
            long vsize = BitConverter.ToUInt32(b, o + 8);
            long va = BitConverter.ToUInt32(b, o + 12);
            long rsize = BitConverter.ToUInt32(b, o + 16);
            long rptr = BitConverter.ToUInt32(b, o + 20);
            sb.AppendLine("sec " + name + " va=0x" + va.ToString("X") + " vsize=0x" + vsize.ToString("X") + " raw=0x" + rptr.ToString("X") + "/0x" + rsize.ToString("X"));
            secs.Add(new long[] { va, vsize, rptr, rsize });
        }
        long textVa = -1, textRaw = -1, textEnd = -1;
        foreach (var s in secs) {
            if (s[0] <= 0x900000 && 0x900000 < s[0] + Math.Max(s[1], s[3])) {
                textVa = s[0]; textRaw = s[2]; textEnd = s[2] + s[3];
                sb.AppendLine("text mapping: rva 0x900000 -> file 0x" + (s[2] + (0x900000 - s[0])).ToString("X"));
                break;
            }
        }
        sb.AppendLine("delta rva-file = 0x" + (textVa - textRaw).ToString("X"));
        Func<long, long> rva2file = r => r - (textVa - textRaw);
        Action<string, long, int> dump = (tag, rva, n) => {
            long f = rva2file(rva);
            sb.Append(tag + " rva=0x" + rva.ToString("X") + " file=0x" + f.ToString("X") + " bytes=");
            for (int i = 0; i < n; i++) sb.Append(b[f + i].ToString("X2") + " ");
            sb.AppendLine();
        };
        dump("GET", 0x8465D0, 8);
        dump("SET", 0x9089A0, 8);
        dump("DLY1", 0xA5D5C4, 8);
        dump("DLY2", 0xA5E722, 5);
        dump("DLY3", 0xA5E754, 5);
        byte[][] pats = new byte[][] {
            new byte[] { 0xF3,0x0F,0x5F,0x83,0xA0,0x00,0x00,0x00 },
            new byte[] { 0xF3,0x0F,0x5F,0x53,0x38 },
            new byte[] { 0xF3,0x0F,0x5F,0x53,0x3C },
            new byte[] { 0xF3,0x0F,0x10,0x41,0x58,0xC3 },
            new byte[] { 0xF3,0x0F,0x11,0x49,0x58,0xC3 }
        };
        string[] tags = { "p_dly1", "p_dly2", "p_dly3", "p_get", "p_set" };
        for (int p = 0; p < pats.Length; p++) {
            byte[] pat = pats[p];
            int hits = 0;
            for (long i = textRaw; i < textEnd - pat.Length; i++) {
                bool ok = true;
                for (int k = 0; k < pat.Length; k++) if (b[i + k] != pat[k]) { ok = false; break; }
                if (ok) {
                    sb.AppendLine(tags[p] + " hit file=0x" + i.ToString("X") + " rva=0x" + (i + (textVa - textRaw)).ToString("X"));
                    if (++hits >= 6) break;
                }
            }
            if (hits == 0) sb.AppendLine(tags[p] + " no hit");
        }
        return sb.ToString();
    }
}
'@
Add-Type -TypeDefinition $src -Language CSharp
$dll = 'C:\Program Files (x86)\Steam\steamapps\common\Rob Run\GameAssembly.dll'
[PeScan]::Run($dll) | Tee-Object -FilePath 'C:\Users\ABC\Desktop\Cheats\2\RRTool_Public_NoKey\_dump\2026-12-02\rva_scan.txt'

