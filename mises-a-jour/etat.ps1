# Description : Verifie si Windows Update est bien bloque (strategies, service, tache)
param($Contexte)

# =====================================================================
# Affiche l'etat de chaque barriere posee par couper.ps1 et un verdict :
#   BLOQUE  : tout est en place
#   ACTIF   : aucun blocage (normal apres reactiver.ps1)
#   PARTIEL : blocage incomplet -> signale en ERREUR dans le resume
# Ce script ne modifie rien.
# =====================================================================

$cleWU   = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
$cleAU   = "$cleWU\AU"
$fichier = 'C:\ProgramData\BoiteAOutils\couper-wu.ps1'

function Get-Valeur($cle, $nom) {
    $p = Get-ItemProperty -Path $cle -Name $nom -ErrorAction SilentlyContinue
    if ($p) { return $p.$nom }
    return $null
}

$controles = New-Object System.Collections.Generic.List[object]

# Essentiel = compte pour le verdict ; sinon simple information
function Add-Controle($element, $attendu, $actuel, $essentiel = $true, $ok = $null) {
    $texte = "$actuel"
    if ($null -eq $actuel -or $texte -eq '') { $texte = '(absent)' }
    if ($null -eq $ok) { $ok = ($texte -eq "$attendu") }
    $controles.Add([pscustomobject]@{
        Element   = $element
        Attendu   = "$attendu"
        Actuel    = $texte
        Bloque    = [bool]$ok
        Essentiel = [bool]$essentiel
    })
}

# --- 1. Strategies ------------------------------------------------------
Add-Controle 'Pas de MAJ automatique'  1                  (Get-Valeur $cleAU 'NoAutoUpdate')
Add-Controle 'Utiliser serveur local'  1                  (Get-Valeur $cleAU 'UseWUServer')
Add-Controle 'Serveur WUServer'        'http://127.0.0.1' (Get-Valeur $cleWU 'WUServer')
Add-Controle 'Serveur WUStatusServer'  'http://127.0.0.1' (Get-Valeur $cleWU 'WUStatusServer')
Add-Controle 'Pas d''acces internet WU' 1                 (Get-Valeur $cleWU 'DoNotConnectToWindowsUpdateInternetLocations')

# --- 2. Service ----------------------------------------------------------
$svc = Get-Service -Name wuauserv
Add-Controle 'Service - demarrage' 'Disabled' $svc.StartType
Add-Controle 'Service - etat'      'Stopped'  $svc.Status -essentiel $false

# --- 3. Tache planifiee --------------------------------------------------
$tache = Get-ScheduledTask -TaskName 'CouperWindowsUpdate' -TaskPath '\BoiteAOutils\' -ErrorAction SilentlyContinue
if ($tache) {
    Add-Controle 'Tache planifiee' 'presente' 'presente'
    Add-Controle 'Tache - etat' 'Ready' $tache.State -ok ($tache.State -ne 'Disabled')

    $info = Get-ScheduledTaskInfo -InputObject $tache
    switch ($info.LastTaskResult) {
        0       { $resultat = 'reussie' }
        267011  { $resultat = 'jamais executee' }
        default { $resultat = "code $($info.LastTaskResult)" }
    }
    Add-Controle 'Tache - derniere exec.' 'reussie' $resultat -essentiel $false -ok ($resultat -ne "code $($info.LastTaskResult)")
}
else {
    Add-Controle 'Tache planifiee' 'presente' $null
}

$present = $null
if (Test-Path $fichier) { $present = 'present' }
Add-Controle 'Script de la tache' 'present' $present

# --- 4. Affichage --------------------------------------------------------
Write-Host ""
Write-Host ("{0,-6} {1,-26} {2,-18} {3}" -f '', 'Element', 'Attendu', 'Actuel')
foreach ($c in $controles) {
    if ($c.Bloque) { $marque = '[OK]'; $couleur = 'Green' }
    elseif ($c.Essentiel) { $marque = '[--]'; $couleur = 'Red' }
    else { $marque = '[i]'; $couleur = 'Yellow' }
    Write-Host ("{0,-6} {1,-26} {2,-18} {3}" -f $marque, $c.Element, $c.Attendu, $c.Actuel) -ForegroundColor $couleur
}

if ($tache) {
    Write-Host ""
    Write-Host "Derniere execution de la tache : $($info.LastRunTime)"
    Write-Host "Prochaine execution            : $($info.NextRunTime)"
}

# --- 5. Verdict ----------------------------------------------------------
$essentiels = @($controles | Where-Object Essentiel)
$nbBloques  = @($essentiels | Where-Object Bloque).Count

Write-Host ""
if ($nbBloques -eq $essentiels.Count) {
    Write-Host "VERDICT : BLOQUE - Windows Update est completement bloque." -ForegroundColor Green
}
elseif ($nbBloques -eq 0) {
    Write-Host "VERDICT : ACTIF - aucun blocage (normal apres 'reactiver')." -ForegroundColor Yellow
}
else {
    Write-Host "VERDICT : PARTIEL - blocage incomplet ($nbBloques/$($essentiels.Count)). Relancez 'couper'." -ForegroundColor Red
    throw "Blocage partiel de Windows Update ($nbBloques/$($essentiels.Count) barrieres en place)"
}
