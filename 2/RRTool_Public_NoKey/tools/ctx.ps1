param([string]$Rvas)
$dump = 'C:\Users\ABC\Desktop\Cheats\2\RRTool_Public_NoKey\_dump\2026-12-02\dump.cs'
$dll = 'C:\Program Files (x86)\Steam\steamapps\common\Rob Run\GameAssembly.dll'
$b = [System.IO.File]::ReadAllBytes($dll)
$e = [BitConverter]::ToInt32($b, 0x3C)
$st = $e + 24 + [BitConverter]::ToUInt16($b, $e + 20)
$n = [BitConverter]::ToUInt16($b, $e + 6)
$textRt = 0; $textVa = 0
for ($i = 0; $i -lt $n; $i++) {
    $o = $st + $i * 40
    if ([System.Text.Encoding]::ASCII.GetString($b, $o, 8).TrimEnd([char]0) -eq '.text') {
        $textVa = [BitConverter]::ToUInt32($b, $o + 12); $textRt = [BitConverter]::ToUInt32($b, $o + 20)
    }
}
$list = New-Object System.Collections.Generic.List[object]
$pend = -1
foreach ($line in [System.IO.File]::ReadLines($dump)) {
    $s = $line.Trim()
    if ($s.StartsWith('// RVA: 0x')) { $pend = [Convert]::ToInt64($s.Split(' ')[2], 16); continue }
    if ($pend -ge 0 -and $s.Contains('(') -and -not $s.StartsWith('//')) { $list.Add([pscustomobject]@{ rva = $pend; name = $s }); $pend = -1 }
}
foreach ($r in $Rvas.Split(',')) {
    $rva = [Convert]::ToInt64($r, 16)
    $best = $list | Where-Object { $_.rva -le $rva } | Sort-Object rva | Select-Object -Last 1
    $next = $list | Where-Object { $_.rva -gt $rva } | Sort-Object rva | Select-Object -First 1
    'cible 0x{0:X}' -f $rva
    '  methode porteuse : 0x{0:X} {1}' -f $best.rva, $best.name
    '  methode suivante  : 0x{0:X} {1}' -f $next.rva, $next.name
    $fo = $textRt + ($rva - $textVa)
    $ctx = ($b[($fo - 24)..($fo + 24)] | ForEach-Object { $_.ToString('X2') }) -join ' '
    "  contexte -24/+24 : $ctx"
}
