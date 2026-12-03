$f='C:\Users\ABC\Desktop\Cheats\2\RRTool_Public_NoKey\_dump\2026-12-02\dump.cs'
$want = @('BattleCameraModel','CharacterTransformModel','TransformModel','CharacterReplicatedTransformModel','HealthModel','InVehicleModel')
$n = 0; $left = 0
foreach ($l in [System.IO.File]::ReadLines($f)) {
    $n++
    if ($left -gt 0) {
        $left--
        if ($l -match '^\}') { $left = 0; continue }
        if ($l -match '// RVA') { continue }
        if ($l -match '// 0x') { "$n`: $($l.Trim())" }
        continue
    }
    if ($l -match '^public class (\w+)') { if ($want -contains $matches[1]) { "=== $($matches[1]) $n"; $left = 60 } }
}
