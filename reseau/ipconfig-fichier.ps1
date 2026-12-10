# Description : Enregistre ipconfig /all dans resultats\reseau\<poste>_<date>.txt sur la cle
param($Contexte)

# Dossier resultats de la cle (fourni par outils.ps1 / lancer.bat)
# Jamais envoye automatiquement sur GitHub.
if (-not $Contexte -or -not $Contexte.DossierResultats) {
    throw "Dossier resultats inconnu : lancez ce script depuis lancer.bat (outils.ps1 a jour)."
}

$dossier = Join-Path $Contexte.DossierResultats 'reseau'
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
Write-Host "Pour l'envoyer sur GitHub : deplacez-le dans logs\ puis lancez envoyer-logs.bat."
