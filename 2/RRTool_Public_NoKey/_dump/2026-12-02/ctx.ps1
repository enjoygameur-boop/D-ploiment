$src = @'
using System;
using System.IO;

public class Ctx {
    public static string Run(string path) {
        byte[] b = File.ReadAllBytes(path);
        var sb = new System.Text.StringBuilder();
        long delta = 0xC00;
        long[] hits = new long[] { 0xA68264, 0xA6914C, 0xA693C2, 0xA6917E, 0xA693F4 };
        foreach (long rva in hits) {
            long f = rva - delta;
            sb.AppendLine("--- rva 0x" + rva.ToString("X"));
            for (long i = f - 0x40; i < f + 0x40; i++) {
                sb.Append(b[i].ToString("X2") + " ");
                if ((i - (f - 0x40)) % 16 == 15) sb.AppendLine();
            }
        }
        return sb.ToString();
    }
}
'@
Add-Type -TypeDefinition $src -Language CSharp
[Ctx]::Run('C:\Program Files (x86)\Steam\steamapps\common\Rob Run\GameAssembly.dll') | Tee-Object -FilePath 'C:\Users\ABC\Desktop\Cheats\2\RRTool_Public_NoKey\_dump\2026-12-02\ctx.txt' | Out-String -Width 200

