# =====================================================================
#  outils.ps1 - Boite a outils (lance par lancer.bat)
#
#  MODE MENU (le plus simple)
#    lancer.bat              affiche les categories, puis les scripts,
#                            on choisit avec les numeros (ex: 1 ou 1,3)
#
#  MODE DIRECT (sans menu)
#    lancer.bat /mises-a-jour couper
#    lancer.bat /deploiement salle-A
#    lancer.bat /mises-a-jour couper /imprimantes salleA-laser
#    lancer.bat /liste       tout ce qui est disponible
#    lancer.bat /aide        ce mode d'emploi
#    Ajouter /arret pour s'arreter a la premiere erreur.
#
#  ORGANISATION DU DEPOT
#    Chaque DOSSIER = une categorie du menu (deploiement, imprimantes...)
#    Dans une categorie :
#      - un fichier  nom.ps1   = un script
#      - un dossier  nom\      = une sequence : tous ses .ps1 sont
#                                executes par ordre alphabetique
#                                (10-xxx.ps1, 20-xxx.ps1...)
#    Les dossiers commencant par _ sont caches (ex: _commun).
#
#  DESCRIPTION AFFICHEE DANS LE MENU
#    script    : une ligne   # Description : ...   en haut du fichier
#    sequence  : un fichier  description.txt   dans le dossier
#
#  Chaque script peut recevoir le contexte avec : param($Contexte)
#  ($Contexte.DossierResultats = dossier resultats de la cle,
#   $Contexte.DossierLogs = journaux d'execution, $Contexte.NomPoste...)
#  Les fichiers produits par les scripts vont dans DossierResultats :
#  ils ne sont JAMAIS envoyes sur GitHub automatiquement.
#  Pas d'accents dans les scripts (encodage Windows PowerShell 5.1).
# =====================================================================

$Racine         = $PSScriptRoot
$DossierSecrets = Join-Path (Split-Path $Racine -Parent) 'secrets'   # sur la cle, hors depot
$Exclus         = @('.git', 'logs-local', 'resultats-local')

# ---------------------------------------------------------------------
# 1. Lire les parametres :  /categorie nom nom /categorie nom ...
# ---------------------------------------------------------------------
$DossierLogs    = $null
$DossierResultats = $null
$ArretSurErreur = $false
$ModeListe      = $false
$ModeAide       = $false
$demandes       = New-Object System.Collections.Generic.List[object]
$optionCourante = $null

foreach ($arg in $args) {
    if ($arg -like '/*') {
        $optionCourante = $arg.Substring(1).ToLower()
        switch ($optionCourante) {
            'arret' { $ArretSurErreur = $true; $optionCourante = $null }
            'liste' { $ModeListe = $true;      $optionCourante = $null }
            'aide'  { $ModeAide = $true;       $optionCourante = $null }
        }
        continue
    }
    if (-not $optionCourante) {
        Write-Host "ERREUR : '$arg' n'est precede d'aucune categorie (/deploiement, /imprimantes...)." -ForegroundColor Red
        exit 1
    }
    if ($optionCourante -eq 'logs') { $DossierLogs = $arg; $optionCourante = $null; continue }
    if ($optionCourante -eq 'resultats') { $DossierResultats = $arg; $optionCourante = $null; continue }
    foreach ($nom in ($arg -split ',')) {
        if ($nom.Trim()) { $demandes.Add([pscustomobject]@{ Categorie = $optionCourante; Nom = $nom.Trim() }) }
    }
}
if (-not $DossierLogs) { $DossierLogs = Join-Path $Racine 'logs-local' }
if (-not $DossierResultats) { $DossierResultats = Join-Path $Racine 'resultats-local' }

# ---------------------------------------------------------------------
# 2. Lecture du contenu du depot
# ---------------------------------------------------------------------
function Test-NomValide($nom) { return ($nom -match '^[\w-]+$') }   # pas de chemin, pas de ..\

function Get-Categories {
    Get-ChildItem $Racine -Directory |
        Where-Object { $Exclus -notcontains $_.Name -and $_.Name -notlike '_*' } |
        Sort-Object Name
}

function Get-Elements($categorie) {
    $dossier = Join-Path $Racine $categorie
    $liste = @()
    $liste += Get-ChildItem $dossier -Filter '*.ps1' -File | ForEach-Object { [pscustomobject]@{ Nom = $_.BaseName; Chemin = $_.FullName } }
    $liste += Get-ChildItem $dossier -Directory | Where-Object { $_.Name -notlike '_*' } | ForEach-Object { [pscustomobject]@{ Nom = $_.Name; Chemin = $_.FullName } }
    $liste | Sort-Object Nom
}

function Get-Description($chemin) {
    if (Test-Path $chemin -PathType Container) {
        $txt = Join-Path $chemin 'description.txt'
        if (Test-Path $txt) { return (Get-Content $txt -TotalCount 1) }
        $n = @(Get-ChildItem $chemin -Filter '*.ps1' -File).Count
        return "(sequence de $n script(s))"
    }
    foreach ($ligne in (Get-Content $chemin -TotalCount 10)) {
        if ($ligne -match '^#\s*Description\s*:\s*(.+)$') { return $Matches[1] }
    }
    return ''
}

# Transforme "/categorie nom" en liste de scripts a executer
function Resolve-Demande($categorie, $nom) {
    if (-not (Test-NomValide $categorie) -or -not (Test-NomValide $nom)) {
        throw "Nom invalide : /$categorie $nom (lettres, chiffres, - et _ seulement)"
    }
    $dossier = Join-Path $Racine $categorie
    if ($Exclus -contains $categorie -or $categorie -like '_*' -or -not (Test-Path $dossier -PathType Container)) {
        throw "Categorie inconnue : /$categorie"
    }
    $fichier = Join-Path $dossier "$nom.ps1"
    $sous    = Join-Path $dossier $nom
    if (Test-Path $fichier -PathType Leaf) {
        [pscustomobject]@{ Groupe = $categorie; Fichier = (Get-Item $fichier) }
    }
    elseif (Test-Path $sous -PathType Container) {
        Get-ChildItem $sous -Filter '*.ps1' -File | Sort-Object Name | ForEach-Object {
            [pscustomobject]@{ Groupe = "$categorie\$nom"; Fichier = $_ }
        }
    }
    else {
        throw "Introuvable : /$categorie $nom"
    }
}

function Show-Liste {
    foreach ($cat in Get-Categories) {
        Write-Host ""
        Write-Host "/$($cat.Name)" -ForegroundColor Cyan
        foreach ($el in Get-Elements $cat.Name) {
            Write-Host ("   {0,-25} {1}" -f $el.Nom, (Get-Description $el.Chemin))
        }
    }
}

# ---------------------------------------------------------------------
# 3. Executer une liste de scripts (avec journal et resume)
# ---------------------------------------------------------------------
function Invoke-Lot($items, $titre) {
    $identite = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
    if (-not $identite.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        Write-Host "ERREUR : lancez lancer.bat en administrateur (clic droit > Executer en tant qu'administrateur)." -ForegroundColor Red
        return 1
    }

    New-Item -ItemType Directory -Path $DossierLogs -Force | Out-Null
    $nomLog = $titre -replace '[^\w-]+', '_'
    if ($nomLog.Length -gt 60) { $nomLog = $nomLog.Substring(0, 60) }
    $FichierLog = Join-Path $DossierLogs "$($env:COMPUTERNAME)_$(Get-Date -Format 'yyyy-MM-dd_HHmmss')_$nomLog.log"
    Start-Transcript -Path $FichierLog | Out-Null

    Write-Host "=== Execution : $titre ==="
    Write-Host "Poste   : $env:COMPUTERNAME"
    Write-Host "Date    : $(Get-Date -Format 'dd/MM/yyyy HH:mm')"
    Write-Host "Windows : $((Get-CimInstance Win32_OperatingSystem).Caption)"
    Write-Host ""

    $Contexte = @{
        Racine         = $Racine
        DossierSecrets = $DossierSecrets
        DossierLogs    = $DossierLogs
        DossierResultats = $DossierResultats
        NomPoste       = $env:COMPUTERNAME
    }

    $resultats = New-Object System.Collections.Generic.List[object]
    try {
        foreach ($item in $items) {
            Write-Host "--- [$($item.Groupe)] $($item.Fichier.Name) ---" -ForegroundColor Cyan
            $debut = Get-Date
            try {
                $ErrorActionPreference = 'Stop'
                & $item.Fichier.FullName -Contexte $Contexte | Out-Host
                $statut = 'OK'
                Write-Host "OK" -ForegroundColor Green
            }
            catch {
                $statut = 'ERREUR'
                Write-Host "ERREUR : $($_.Exception.Message)" -ForegroundColor Red
            }
            $resultats.Add([pscustomobject]@{
                Groupe   = $item.Groupe
                Script   = $item.Fichier.Name
                Statut   = $statut
                Secondes = [int]((Get-Date) - $debut).TotalSeconds
            })
            if ($statut -eq 'ERREUR' -and $ArretSurErreur) {
                Write-Host "Arret demande (/arret) : scripts suivants non executes." -ForegroundColor Yellow
                break
            }
        }
    }
    finally {
        Write-Host ""
        Write-Host "=== Resume ==="
        $resultats | Format-Table -AutoSize | Out-String | Write-Host
        $nbErreurs = @($resultats | Where-Object Statut -eq 'ERREUR').Count
        if ($nbErreurs -eq 0) { Write-Host "Termine sans erreur." -ForegroundColor Green }
        else                  { Write-Host "Termine avec $nbErreurs erreur(s)." -ForegroundColor Red }
        Write-Host "Journal : $FichierLog"
        Stop-Transcript | Out-Null
    }
    return $nbErreurs
}

# ---------------------------------------------------------------------
# 4. Menu interactif
# ---------------------------------------------------------------------
function Read-Numeros($saisie, $max) {
    $nums = @()
    foreach ($p in ($saisie -split '[,\s]+')) {
        if (-not $p) { continue }
        if ($p -notmatch '^\d+$' -or [int]$p -lt 1 -or [int]$p -gt $max) { return $null }
        $nums += [int]$p
    }
    if ($nums.Count -eq 0) { return $null }
    return ,$nums
}

function Start-Menu {
    # Vider le clavier : la touche Entree tapee apres O/N dans lancer.bat
    # restait en attente et etait lue comme un choix vide.
    try { $Host.UI.RawUI.FlushInputBuffer() } catch { }
    while ($true) {
        Write-Host ""
        Write-Host "============ BOITE A OUTILS ============" -ForegroundColor Cyan
        $cats = @(Get-Categories)
        for ($i = 0; $i -lt $cats.Count; $i++) {
            Write-Host ("  {0}. {1}" -f ($i + 1), $cats[$i].Name)
        }
        Write-Host "  Q. Quitter"
        $saisie = Read-Host "Categorie"
        if ($saisie -match '^[qQ]$') { return }
        if (-not $saisie.Trim()) { continue }          # Entree seule : on reaffiche le menu
        $n = Read-Numeros $saisie $cats.Count
        if ($null -eq $n -or $n.Count -ne 1) { Write-Host "Choix invalide." -ForegroundColor Yellow; continue }
        $cat = $cats[$n[0] - 1].Name

        $elements = @(Get-Elements $cat)
        if ($elements.Count -eq 0) { Write-Host "Aucun script dans $cat." -ForegroundColor Yellow; continue }
        Write-Host ""
        Write-Host "------------ $cat ------------" -ForegroundColor Cyan
        for ($i = 0; $i -lt $elements.Count; $i++) {
            Write-Host ("  {0}. {1,-25} {2}" -f ($i + 1), $elements[$i].Nom, (Get-Description $elements[$i].Chemin))
        }
        Write-Host "  R. Retour"
        $saisie = Read-Host "Script(s) a executer (ex: 1 ou 1,3)"
        if ($saisie -match '^[rR]?$') { continue }
        $nums = Read-Numeros $saisie $elements.Count
        if ($null -eq $nums) { Write-Host "Choix invalide." -ForegroundColor Yellow; continue }

        $noms  = @($nums | ForEach-Object { $elements[$_ - 1].Nom })
        $items = New-Object System.Collections.Generic.List[object]
        try {
            foreach ($nom in $noms) { foreach ($x in (Resolve-Demande $cat $nom)) { $items.Add($x) } }
        }
        catch { Write-Host "ERREUR : $($_.Exception.Message)" -ForegroundColor Red; continue }

        Write-Host ""
        Write-Host "A executer : $cat > $($noms -join ', ')"
        $ok = Read-Host "Confirmer ? (O/N)"
        if ($ok -notmatch '^[oOyY]$') { continue }

        Invoke-Lot $items "$cat-$($noms -join '-')" | Out-Null
        Read-Host "Appuyez sur Entree pour revenir au menu" | Out-Null
    }
}

# ---------------------------------------------------------------------
# 5. Programme principal
# ---------------------------------------------------------------------
if ($ModeAide) {
    foreach ($ligne in (Get-Content $PSCommandPath)) {
        if ($ligne -notmatch '^#') { break }
        Write-Host ($ligne -replace '^# ?', '')
    }
    exit 0
}
if ($ModeListe) { Show-Liste; exit 0 }
if ($demandes.Count -eq 0) { Start-Menu; exit 0 }

# Mode direct : tout verifier avant de lancer quoi que ce soit
$items   = New-Object System.Collections.Generic.List[object]
$erreurs = @()
foreach ($d in $demandes) {
    try { foreach ($x in (Resolve-Demande $d.Categorie $d.Nom)) { $items.Add($x) } }
    catch { $erreurs += $_.Exception.Message }
}
if ($erreurs.Count -gt 0) {
    $erreurs | ForEach-Object { Write-Host "ERREUR : $_" -ForegroundColor Red }
    Write-Host "Rien n'a ete execute. Tapez  lancer.bat /liste  pour voir les choix possibles."
    exit 1
}

$titre = ($demandes | ForEach-Object { "$($_.Categorie)-$($_.Nom)" }) -join '_'
$nb = Invoke-Lot $items $titre
if ($nb -eq 0) { exit 0 } else { exit 1 }
