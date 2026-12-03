$src = @'
using System;
using System.IO;

public class Diff {
    static byte[] b;
    public static string Run(string path) {
        b = File.ReadAllBytes(path);
        long delta = 0xC00;
        long[] s = new long[] { 0xA68264, 0xA6914C, 0xA6917E, 0xA693C2, 0xA693F4 };
        var sb = new System.Text.StringBuilder();
        foreach (long r in s) {
            long f = r - delta;
            sb.AppendLine("rva 0x" + r.ToString("X") + " :");
            for (int i = -16; i < 16; i++) sb.Append(b[f + i].ToString("X2") + " ");
            sb.AppendLine();
        }
        sb.AppendLine("delta dly2 A->A' = 0x" + (0xA693C2 - 0xA6914C).ToString("X"));
        sb.AppendLine("delta dly3 A->A' = 0x" + (0xA693F4 - 0xA6917E).ToString("X"));
        int diff = 0;
        for (int i = -16; i < 16; i++) if (b[0xA6914C - delta + i] != b[0xA693C2 - delta + i]) diff++;
        sb.AppendLine("octets differents entre les deux copies de dly2 sur 32 : " + diff);
        diff = 0;
        for (int i = -16; i < 16; i++) if (b[0xA6917E - delta + i] != b[0xA693F4 - delta + i]) diff++;
        sb.AppendLine("octets differents entre les deux copies de dly3 sur 32 : " + diff);
        return sb.ToString();
    }
}
'@
Add-Type -TypeDefinition $src -Language CSharp
[Diff]::Run('C:\Program Files (x86)\Steam\steamapps\common\Rob Run\GameAssembly.dll') | Tee-Object -FilePath 'C:\Users\ABC\Desktop\Cheats\2\RRTool_Public_NoKey\_dump\2026-12-02\dly_sites.txt'

