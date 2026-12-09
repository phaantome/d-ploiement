# Description : Annule le blocage et relance Windows Update (campagne de mises a jour)
param($Contexte)

# --- 1. Supprimer la tache planifiee et son script ----------------------
if (Get-ScheduledTask -TaskName 'CouperWindowsUpdate' -TaskPath '\BoiteAOutils\' -ErrorAction SilentlyContinue) {
    Unregister-ScheduledTask -TaskName 'CouperWindowsUpdate' -TaskPath '\BoiteAOutils\' -Confirm:$false
    Write-Host "Tache planifiee supprimee."
}
Remove-Item -Path 'C:\ProgramData\BoiteAOutils\couper-wu.ps1' -Force -ErrorAction SilentlyContinue

# --- 2. Retirer uniquement les strategies posees par couper.ps1 ----------
$cleWU = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
$cleAU = "$cleWU\AU"
if (Test-Path $cleAU) {
    Remove-ItemProperty -Path $cleAU -Name 'NoAutoUpdate', 'UseWUServer' -ErrorAction SilentlyContinue
}
if (Test-Path $cleWU) {
    Remove-ItemProperty -Path $cleWU -Name 'WUServer', 'WUStatusServer', 'DoNotConnectToWindowsUpdateInternetLocations' -ErrorAction SilentlyContinue
}
Write-Host "Strategies de blocage retirees."

# --- 3. Relancer le service ----------------------------------------------
Set-Service   -Name wuauserv -StartupType Manual
Start-Service -Name wuauserv
Write-Host "Service Windows Update relance."

Write-Host "Mises a jour reactivees. Pensez a relancer 'couper' apres la campagne."
