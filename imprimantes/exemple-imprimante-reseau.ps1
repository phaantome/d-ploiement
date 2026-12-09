# Description : MODELE - ajoute une imprimante reseau par adresse IP (a adapter)
param($Contexte)

# ---- A adapter ----------------------------------------------------
$Nom    = 'Imprimante Salle A'
$IP     = '192.168.1.50'
$Pilote = 'NOM EXACT DU PILOTE'   # voir la liste avec : Get-PrinterDriver
# -------------------------------------------------------------------

if (-not (Get-PrinterDriver -Name $Pilote -ErrorAction SilentlyContinue)) {
    $dispo = (Get-PrinterDriver | Select-Object -ExpandProperty Name) -join ', '
    throw "Pilote '$Pilote' absent du poste. Pilotes presents : $dispo"
}

$Port = "IP_$IP"
if (-not (Get-PrinterPort -Name $Port -ErrorAction SilentlyContinue)) {
    Add-PrinterPort -Name $Port -PrinterHostAddress $IP
}
if (-not (Get-Printer -Name $Nom -ErrorAction SilentlyContinue)) {
    Add-Printer -Name $Nom -DriverName $Pilote -PortName $Port
}

Write-Host "Imprimante '$Nom' prete ($IP)."
