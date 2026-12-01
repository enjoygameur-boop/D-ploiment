# Dreww - desinstallation.
# Retire le dossier produit, le raccourci, la cle de liaison et la licence.
$ErrorActionPreference = "SilentlyContinue"
function Test-Admin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    (New-Object Security.Principal.WindowsPrincipal($id)).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator)
}
if (-not (Test-Admin)) {
    $src = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }
    Start-Process powershell -Verb RunAs -ArgumentList @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $src "DESINSTALLER.ps1"))
    return
}
Write-Host ""
Write-Host "=== Desinstallation de Dreww ==="
Write-Host ""
Get-Process DrewwLoader, RobRunAIO, RobRunPort, kd2 | Stop-Process -Force
Write-Host "1/4  Raccourci"
Remove-Item (Join-Path ([Environment]::GetFolderPath("Desktop")) "Dreww.lnk") -Force
Write-Host "2/4  Dossier produit"
Remove-Item "C:\Dreww" -Recurse -Force
Write-Host "3/4  Cle de liaison"
Remove-Item "HKLM:\SOFTWARE\Dreww" -Recurse -Force
Write-Host "4/4  Licence"
Remove-Item (Join-Path $env:LOCALAPPDATA "Dreww") -Recurse -Force
Write-Host ""
Write-Host "Termine. La licence est supprimee: demande-en une nouvelle pour reinstaller."
