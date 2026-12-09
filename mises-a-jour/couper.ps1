# Description : Desactive les mises a jour automatiques de Windows
param($Contexte)

# 1. Strategie "pas de mise a jour automatique" (Windows Pro / Education / Entreprise)
$cle = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'
if (-not (Test-Path $cle)) { New-Item -Path $cle -Force | Out-Null }
Set-ItemProperty -Path $cle -Name 'NoAutoUpdate' -Value 1 -Type DWord

# 2. Arret et desactivation du service Windows Update
#    (Windows peut parfois le reactiver tout seul ; la strategie ci-dessus reste en place)
Stop-Service -Name wuauserv -Force -ErrorAction SilentlyContinue
Set-Service  -Name wuauserv -StartupType Disabled

Write-Host "Mises a jour automatiques desactivees."
