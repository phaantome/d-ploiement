# Description : Bloque totalement Windows Update (strategies + service + tache planifiee)
param($Contexte)

# =====================================================================
# Objectif : le poste ne doit PLUS rechercher ni installer de mises a jour.
# Trois barrieres :
#   1. Strategies : pas de mise a jour auto + serveur de mise a jour factice
#      (127.0.0.1) : meme si le service redemarre, il ne trouve rien.
#   2. Service wuauserv arrete et desactive.
#   3. Tache planifiee (SYSTEM) qui recoupe le service au demarrage
#      et toutes les heures, car Windows le reactive parfois tout seul.
# Annulation complete : mises-a-jour\reactiver.ps1
# =====================================================================

$cleWU = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
$cleAU = "$cleWU\AU"
foreach ($cle in @($cleWU, $cleAU)) {
    if (-not (Test-Path $cle)) { New-Item -Path $cle -Force | Out-Null }
}

# --- 1. Strategies -----------------------------------------------------
Set-ItemProperty -Path $cleAU -Name 'NoAutoUpdate' -Value 1 -Type DWord
Set-ItemProperty -Path $cleAU -Name 'UseWUServer'  -Value 1 -Type DWord
Set-ItemProperty -Path $cleWU -Name 'WUServer'       -Value 'http://127.0.0.1' -Type String
Set-ItemProperty -Path $cleWU -Name 'WUStatusServer' -Value 'http://127.0.0.1' -Type String
Set-ItemProperty -Path $cleWU -Name 'DoNotConnectToWindowsUpdateInternetLocations' -Value 1 -Type DWord
Write-Host "Strategies appliquees (serveur de mise a jour factice)."

# --- 2. Service --------------------------------------------------------
Stop-Service -Name wuauserv -Force -ErrorAction SilentlyContinue
Set-Service  -Name wuauserv -StartupType Disabled
Write-Host "Service Windows Update arrete et desactive."

# --- 3. Tache planifiee de surveillance ----------------------------------
$dossier = 'C:\ProgramData\BoiteAOutils'
$script  = Join-Path $dossier 'couper-wu.ps1'
New-Item -ItemType Directory -Path $dossier -Force | Out-Null
@'
$s = Get-Service -Name wuauserv
if ($s.StartType -ne 'Disabled') { Set-Service -Name wuauserv -StartupType Disabled }
if ($s.Status -ne 'Stopped')     { Stop-Service -Name wuauserv -Force }
'@ | Set-Content -Path $script -Encoding ASCII

$action     = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$script`""
$auDemarrage = New-ScheduledTaskTrigger -AtStartup
$chaqueHeure = New-ScheduledTaskTrigger -Once -At (Get-Date) -RepetitionInterval (New-TimeSpan -Hours 1) -RepetitionDuration (New-TimeSpan -Days 3650)
$compte     = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
$reglages   = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable

Register-ScheduledTask -TaskName 'CouperWindowsUpdate' -TaskPath '\BoiteAOutils\' `
    -Action $action -Trigger @($auDemarrage, $chaqueHeure) -Principal $compte -Settings $reglages `
    -Description 'Garde Windows Update desactive (cree par la boite a outils)' -Force | Out-Null
Write-Host "Tache planifiee \BoiteAOutils\CouperWindowsUpdate creee (demarrage + toutes les heures)."

Write-Host "Windows Update est bloque sur ce poste."
