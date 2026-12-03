$base = 'C:\Users\ABC\Desktop\Cheats\2\RRTool_Public_NoKey'
$src = @'
using System;
using System.IO;
using System.Collections.Generic;
using System.Text.RegularExpressions;
using System.Globalization;

public class Audit {
    static Dictionary<string, KeyValuePair<long, int>> f = new Dictionary<string, KeyValuePair<long, int>>();

    public static string Run(string dump, string[] headers) {
        string cls = null; int ln = 0;
        foreach (var line in File.ReadLines(dump)) {
            ln++;
            var s = line.Trim();
            if (s.StartsWith("public class ") || s.StartsWith("public sealed class ") || s.StartsWith("public abstract class ") || s.StartsWith("internal class ")) {
                int a = s.IndexOf("class ") + 6; int b = a;
                while (b < s.Length && (char.IsLetterOrDigit(s[b]) || s[b] == '_' || s[b] == '`')) b++;
                cls = s.Substring(a, b - a);
                continue;
            }
            if (s.StartsWith("// RVA") || s.StartsWith("// ") || s.StartsWith("[")) continue;
            var m = Regex.Match(s, "// (0x[0-9A-Fa-f]+)$");
            if (m.Success && cls != null && s.Contains(";")) {
                var name = s.Substring(0, s.IndexOf(';'));
                if (name.Contains("k__BackingField")) {
                    int bf = name.IndexOf("k__BackingField");
                    int lt = name.LastIndexOf('<', bf); int gt = name.IndexOf('>', lt);
                    name = name.Substring(lt + 1, gt - lt - 1);
                } else {
                    int sp = name.LastIndexOf(' ');
                    if (sp >= 0) name = name.Substring(sp + 1);
                }
                var key = cls + "|" + name.Trim();
                if (!f.ContainsKey(key)) f[key] = new KeyValuePair<long, int>(long.Parse(m.Groups[1].Value.Substring(2), NumberStyles.HexNumber), ln);
            }
        }
        var sb = new System.Text.StringBuilder();
        sb.AppendLine("| constante | classe.champ annonce | valeur en-tete | offset reel | ligne | statut |");
        sb.AppendLine("|---|---|---|---|---|---|");
        foreach (var h in headers) {
            foreach (var line in File.ReadLines(h)) {
                var m = Regex.Match(line, @"#define\s+(\w+)\s+(0x[0-9A-Fa-f]+)u?\s*/\*\s*([^*]+?)\s*\*/");
                if (!m.Success) continue;
                var cst = m.Groups[1].Value;
                var val = long.Parse(m.Groups[2].Value.Substring(2), NumberStyles.HexNumber);
                var doc = m.Groups[3].Value.Trim();
                int comma = doc.IndexOf(',');
                if (comma > 0) doc = doc.Substring(0, comma).Trim();
                doc = doc.Replace("<", "").Replace(">", "").Replace(" (static blob)", "").Trim();
                string[] parts = doc.Split('.');
                string fld = parts[parts.Length - 1].Trim();
                string klass = parts.Length > 1 ? parts[parts.Length - 2].Trim() : "?";
                var key = klass + "|" + fld;
                if (!f.ContainsKey(key)) {
                    sb.AppendLine("| " + cst + " | " + klass + "." + fld + " | 0x" + val.ToString("X") + " | ABSENT | - | A VERIFIER |");
                    continue;
                }
                var rec = f[key];
                string st = rec.Key == val ? "identique" : "ECART";
                sb.AppendLine("| " + cst + " | " + klass + "." + fld + " | 0x" + val.ToString("X") + " | 0x" + rec.Key.ToString("X") + " | " + rec.Value + " | " + st + " |");
            }
        }
        return sb.ToString();
    }
}
'@
Add-Type -TypeDefinition $src -Language CSharp
[Audit]::Run("$base\_dump\2026-12-02\dump.cs", @("$base\2_src_port\robrun_offsets.h", "$base\2_src_port\robrun_sdk_offsets.h")) | Set-Content "$base\_dump\2026-12-02\audit_constantes.md"
Get-Content "$base\_dump\2026-12-02\audit_constantes.md" | Select-String 'ECART|A VERIFIER'
