$files = @('rr_game.c','rr_esp.c','rr_hiding.h','rr_exp.c')
$base = 'C:\Users\ABC\Desktop\Cheats\2\RRTool_Public_NoKey\2_src_port\'
foreach ($f in $files) {
    $p = $base + $f
    $n = 0
    foreach ($l in [System.IO.File]::ReadLines($p)) {
        $n++
        foreach ($m in [regex]::Matches($l, '0x([0-9A-Fa-f]{2,4})\b')) {
            $v = [Convert]::ToInt64($m.Groups[1].Value, 16)
            if ($v -ge 0x1C0 -and $v -le 0x350) {
                "{0}:{1}: 0x{2}  {3}" -f $f, $n, $m.Groups[1].Value.ToUpper(), $l.Trim()
            }
        }
    }
}
