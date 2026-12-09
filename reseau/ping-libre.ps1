# Description : Ping vers une adresse IP ou un nom a saisir (ping continu dans un terminal)
param($Contexte)

$cible = (Read-Host "Adresse IP ou nom a pinger (ex: 192.168.1.1)").Trim()

# Seulement lettres, chiffres, point, tiret et deux-points (IPv6) :
# empeche d'ajouter une autre commande dans la saisie.
if ($cible -notmatch '^[A-Za-z0-9][A-Za-z0-9.:-]*$') {
    throw "Adresse invalide : '$cible'"
}

# Le ping tourne dans une NOUVELLE fenetre : le menu reste utilisable.
Start-Process -FilePath 'cmd.exe' -ArgumentList '/k', "title Ping $cible & ping -t $cible"
Write-Host "Fenetre de ping vers $cible ouverte (Ctrl+C pour arreter)."
