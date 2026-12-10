# Description : Enregistre ipconfig /all dans logs\reseau\<poste>_<date>.txt sur la cle
param($Contexte)

# Dossier logs de la cle (fourni par outils.ps1 / lancer.bat)
if (-not $Contexte -or -not $Contexte.DossierLogs) {
    throw "Dossier logs inconnu : lancez ce script depuis lancer.bat (outils.ps1 a jour)."
}

$dossier = Join-Path $Contexte.DossierLogs 'reseau'
New-Item -ItemType Directory -Path $dossier -Force | Out-Null

# Un fichier par passage : NOMPOSTE_2026-12-10_1650.txt
$nom     = "{0}_{1}.txt" -f $env:COMPUTERNAME, (Get-Date -Format 'yyyy-MM-dd_HHmm')
$fichier = Join-Path $dossier $nom

$contenu  = @(
    "Poste : $env:COMPUTERNAME"
    "Date  : $(Get-Date -Format 'dd/MM/yyyy HH:mm')"
    ""
)
$contenu += ipconfig /all

$contenu | Set-Content -Path $fichier -Encoding UTF8

Write-Host "ipconfig /all enregistre dans : $fichier"
Write-Host "Il partira sur GitHub au prochain envoyer-logs.bat (logs/reseau/)."
