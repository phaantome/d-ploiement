# Boite a outils

Scripts PowerShell lances depuis une cle USB avec `lancer.bat` (menu interactif).

- Chaque dossier = une categorie du menu (deploiement, imprimantes, mises-a-jour...).
- `nom.ps1` = un script ; `nom\` = une sequence executee par ordre alphabetique.
- Premiere ligne `# Description : ...` = texte affiche dans le menu.
- Dossiers commencant par `_` : caches du menu (`_cle-usb` contient `lancer.bat`, `mettre-a-jour.bat` et `envoyer-logs.bat`).
- Aucun mot de passe ni secret dans ce depot : ils vont dans `secrets\` sur la cle.

Aide complete : `lancer.bat /aide`
