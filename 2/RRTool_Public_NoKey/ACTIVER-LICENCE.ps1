# Dreww - active une licence.
# Ouvre une fenetre, copie le fichier choisi au bon endroit. Aucun droit administrateur.
$ErrorActionPreference = "Stop"
$lic = Join-Path $env:LOCALAPPDATA "Dreww"
New-Item -ItemType Directory -Path $lic -Force | Out-Null
Add-Type -AssemblyName System.Windows.Forms
$dlg = New-Object System.Windows.Forms.OpenFileDialog
$dlg.Title = "Selectionne ton fichier licence.dat"
$dlg.Filter = "Licence (licence.dat)|*.dat|Tous les fichiers|*.*"
if ($dlg.ShowDialog() -ne "OK") {
    Write-Host "Aucun fichier choisi."
    exit 1
}
$dst = Join-Path $lic "licence.dat"
if ($dlg.FileName -ne $dst) { Copy-Item $dlg.FileName $dst -Force }
Write-Host ""
Write-Host "Licence en place."
Write-Host "Relance Dreww par le raccourci du bureau."
