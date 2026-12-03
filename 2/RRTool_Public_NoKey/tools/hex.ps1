param([string]$Rva, [int]$Len = 512)
$dll = 'C:\Program Files (x86)\Steam\steamapps\common\Rob Run\GameAssembly.dll'
$b = [System.IO.File]::ReadAllBytes($dll)
$e = [BitConverter]::ToInt32($b, 0x3C)
$st = $e + 24 + [BitConverter]::ToUInt16($b, $e + 20)
$n = [BitConverter]::ToUInt16($b, $e + 6)
for ($i = 0; $i -lt $n; $i++) {
    $o = $st + $i * 40
    if ([System.Text.Encoding]::ASCII.GetString($b, $o, 8).TrimEnd([char]0) -eq '.text') {
        $va = [BitConverter]::ToUInt32($b, $o + 12); $rp = [BitConverter]::ToUInt32($b, $o + 20)
    }
}
$r = [Convert]::ToInt64($Rva, 16)
$fo = $rp + ($r - $va)
for ($k = 0; $k -lt $Len; $k += 16) {
    $row = ($b[($fo + $k)..($fo + $k + 15)] | ForEach-Object { $_.ToString('X2') }) -join ' '
    '0x{0:X}  {1}' -f ($r + $k), $row
}
