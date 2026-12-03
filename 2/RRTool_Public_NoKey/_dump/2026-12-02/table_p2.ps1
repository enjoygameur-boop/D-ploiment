$src = Get-Content 'C:\Users\ABC\Desktop\Cheats\2\RRTool_Public_NoKey\_dump\2026-12-02\bcm_diff.txt'
$hdr = @{
  'InVehicleModel' = @('RR_OFF_CHAR_INVEH', 0x1D0)
  'StateModel' = @('RR_OFF_CHAR_STATE', 0x1E8)
  'BattleStanceModel' = @('RR_OFF_CHAR_STANCE', 0x1F8)
  'PlayerBattleModel' = @('RR_OFF_CHAR_PBM', 0x260)
}
'| # | offset actuel | champ | en-tete | statut | ligne de dump |'
'|---|---|---|---|---|---|'
foreach ($l in $src) {
    if ($l -notmatch '^\s*(\d+) new=(0x[0-9A-Fa-f]+) line=(\d+) old=(\S+) delta=(\S+)\s+(.+)$') { continue }
    $i=$matches[1]; $off=$matches[2]; $line=$matches[3]; $old=$matches[4]; $delta=$matches[5]; $desc=$matches[6]
    if ([int]$i -lt 55) { continue }
    $fld = ($desc -replace '.*<([^>]+)>k__BackingField.*','$1')
    $col = '—'; $st = 'identique (aucune constante)'
    if ($hdr.ContainsKey($fld)) {
        $col = $hdr[$fld][0] + ' = 0x' + ('{0:X}' -f $hdr[$fld][1])
        if ([Convert]::ToInt64($off,16) -eq $hdr[$fld][1]) { $st = 'corrige' } else { $st = 'A CORRIGER' }
    }
    if ($old -eq 'ABSENT') { $st = 'point d insertion (champ neuf)' }
    "$i | $off | $fld | $col | $st | $line"
}
