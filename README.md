# Boîte à outils sur clé USB

Scripts PowerShell lancés depuis une clé USB pour préparer et dépanner les postes Windows
(poste modèle avant Sysprep et clonage FOG/Clonezilla, puis dépannage d'un poste précis).

## Principe

```
PC d'intervention ──push──► GitHub (ce dépôt, public) ──mettre-a-jour.bat──► clé USB ──lancer.bat──► poste
                                                                             clé USB ──envoyer-logs.bat──► dépôt privé
```

- Les scripts sont écrits et modifiés **uniquement** sur le PC d'intervention, puis poussés ici.
- La clé est une copie en lecture : chaque mise à jour la rend identique à GitHub.
- Les données (journaux, captures, notes) vont dans un **dépôt privé** séparé, jamais ici.

## Organisation de la clé

```
D:\
  PortableGit\          Git portable (git-scm.com, « Portable thumbdrive edition »)
  depot\                copie de ce dépôt (scripts)
  journal\              copie du dépôt privé (reçue par mettre-a-jour.bat)
  resultats\            tout ce que produisent les scripts (JAMAIS envoyé)
    journaux\           journal de chaque exécution du menu
    reseau\             fichiers produits par les outils réseau
  logs\                 BOÎTE D'ENVOI : seulement ce que vous y déposez
  captures\             captures d'écran à envoyer
  pour-claude\          notes pour Claude à envoyer
  secrets\              token_logs.txt + depot_logs.txt (jamais sur GitHub)
  lancer.bat
  mettre-a-jour.bat
  envoyer-logs.bat
```

## Les trois fichiers de la clé (dossier `_cle-usb`)

| Fichier | Rôle | Admin |
|---|---|---|
| `mettre-a-jour.bat` | **Reçoit** : les scripts dans `depot\`, puis (si le jeton est présent) le dépôt privé dans `journal\`. Met aussi à jour `lancer.bat` et `envoyer-logs.bat`. | Non |
| `lancer.bat` | Propose une mise à jour (Non par défaut après 5 s), puis ouvre le menu. | **Oui** |
| `envoyer-logs.bat` | **Envoie** `logs\`, `captures\` et `pour-claude\` vers le dépôt privé (les fichiers sont déplacés dans `journal\`). | Non |

Si `mettre-a-jour.bat` signale une nouvelle version de lui-même, la copier depuis `depot\_cle-usb\` à la racine de la clé.

## Utilisation du menu

```bat
lancer.bat                                   :: menu interactif
lancer.bat /liste                            :: tout ce qui est disponible
lancer.bat /aide                             :: mode d'emploi
lancer.bat /mises-a-jour couper              :: exécution directe
lancer.bat /reseau ipconfig /mises-a-jour etat
lancer.bat /deploiement salle-A /arret       :: s'arrête à la première erreur
```

## Contenu du dépôt

| Catégorie | Scripts |
|---|---|
| `deploiement` | `salle-A` (séquence d'exemple) |
| `imprimantes` | `exemple-imprimante-reseau` (modèle à adapter : nom, IP, pilote) |
| `mises-a-jour` | `couper` (blocage total), `reactiver`, `etat` (vérification) |
| `reseau` | `ipconfig`, `ipconfig-fichier` (dans `resultats\reseau\`), `ping-google`, `ping-libre` |

## Ajouter un outil

- Chaque **dossier** = une catégorie du menu.
- `nom.ps1` = un script ; sous-dossier `nom\` = une séquence exécutée par ordre alphabétique (`10-…`, `20-…`).
- Première ligne `# Description : ...` = texte affiché dans le menu (`description.txt` pour une séquence).
- Noms : lettres, chiffres, `-` et `_` seulement (pas de point, pas d'espace).
- Dossiers commençant par `_` : cachés du menu.
- Pas d'accents dans les `.ps1` (encodage de Windows PowerShell 5.1).
- Un script reçoit `param($Contexte)` : `DossierResultats`, `DossierLogs`, `DossierSecrets`, `NomPoste`, `Racine`.
- Ce qu'un script produit va dans `$Contexte.DossierResultats`.

## Sécurité

- Aucun mot de passe, jeton ni donnée d'élève dans ce dépôt (il est public).
- Le jeton de la clé est limité au dépôt privé : il ne peut pas modifier ces scripts.
- Le jeton n'est jamais enregistré sur les postes. En cas de perte de la clé : révoquer le jeton sur GitHub.

Voir aussi `conversation.md` : résumé de la conception et commandes de vérification et de dépannage.
