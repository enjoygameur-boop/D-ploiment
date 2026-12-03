$new='C:\Users\ABC\Desktop\Cheats\2\RRTool_Public_NoKey\_dump\2026-12-02\dump.cs'
$old='C:\Users\ABC\Desktop\Cheats\2\RRTool_Public_NoKey\tools\Il2CppDumper_TetzkatLipHoka_v6.8.2\out_robrun\dump.cs'
function Fields($path) {
    $n=0; $in=$false; $res=@()
    foreach ($l in [System.IO.File]::ReadLines($path)) {
        $n++
        if (-not $in) {
            if ($l -match '^public class BattleCharacterModel\b') { $in=$true }
            continue
        }
        if ($l -match '^\}') { break }
        if ($l -match '// RVA') { break }
        if ($l -match '// (0x[0-9A-Fa-f]+)\s*$') {
            $off=$matches[1]
            $name=($l -replace '^\s*(private|public|protected|internal)[^ ]*\s+','') -replace '\s*//.*$',''
            $res += [pscustomobject]@{ line=$n; off=$off; name=$name.Trim() }
        }
    }
    ,$res
}
$nf = Fields $new
$of = Fields $old
"nouveau: $($nf.Count) champs, ancien: $($of.Count) champs"
$n=0
foreach ($f in $nf) {
    $n++
    $o = $of | Where-Object { $_.name -eq $f.name } | Select-Object -First 1
    $oldoff = if ($o) { $o.off } else { 'ABSENT' }
    $dx = if ($o) { [Convert]::ToInt64($f.off,16) - [Convert]::ToInt64($o.off,16) } else { '?' }
    "{0,3} new={1} line={2} old={3} delta={4}  {5}" -f $n, $f.off, $f.line, $oldoff, $dx, $f.name
}
