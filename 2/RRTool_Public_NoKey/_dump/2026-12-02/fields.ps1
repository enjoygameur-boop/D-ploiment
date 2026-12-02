$f='C:\Users\ABC\Desktop\Cheats\2\RRTool_Public_NoKey\_dump\2026-12-02\dump.cs'
$want = @('BattleCharacterStateModel','BattleCharacterData','BattleCharacterCommonData','BattleCharacterPublicData','WeaponModel','CrouchModel','PlayerBattleData','BattleCharacterPrivateData','BattleCharacterSlotDescription')
$inClass = $null; $left = 0; $n = 0
foreach ($l in [System.IO.File]::ReadLines($f)) {
    $n++
    if ($left -gt 0) {
        $left--
        if ($l -match '^\}') { $left = 0; $inClass = $null; continue }
        if ($l -match '// RVA') { continue }
        if ($l -match '// 0x') { "$n`: $($l.Trim())" }
        continue
    }
    if ($l -match '^public class (\w+)') {
        if ($want -contains $matches[1]) { "=== $($matches[1]) line $n"; $inClass = $matches[1]; $left = 140 }
    }
}
