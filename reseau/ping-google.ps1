# Description : Ouvre un terminal avec un ping continu vers 8.8.8.8 (Google)
param($Contexte)

# Le ping tourne dans une NOUVELLE fenetre : le menu reste utilisable.
# Pour arreter le ping : Ctrl+C dans la fenetre, puis la fermer.
Start-Process -FilePath 'cmd.exe' -ArgumentList '/k', 'title Ping 8.8.8.8 & ping -t 8.8.8.8'
Write-Host "Fenetre de ping ouverte (Ctrl+C pour arreter)."
