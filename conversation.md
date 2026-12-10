# Conversation : boîte à outils sur clé USB et Windows Update

Résumé des conversations avec Claude (9 et 10 décembre 2026) et **toutes les commandes proposées**, classées par sujet.
Les commandes PowerShell se lancent dans **PowerShell en administrateur**, sauf mention contraire.
Mis à jour le 10/12/2026.

---

## 1. Principe retenu

- Les postes sont préparés sur un **poste modèle**, généralisé avec **Sysprep**, puis clonés (FOG / Clonezilla). Seuls les scripts nécessaires sont copiés sur l'image ; tout le reste passe par la clé.
- Les scripts sont écrits et modifiés sur le **PC d'intervention**, puis envoyés sur GitHub (`git push`) dans le dépôt public `d-ploiement`.
- La **clé USB** contient Git portable, trois fichiers `.bat` et des copies des dépôts.
- Un **dépôt privé** reçoit les journaux, captures d'écran et notes envoyés depuis la clé, ainsi que les réponses de Claude.
- Chaque **dossier** du dépôt est une catégorie du menu, chaque `.ps1` est un script, chaque sous-dossier est une séquence.
- Les dossiers commençant par `_` sont cachés du menu (`_cle-usb`).
- Aucun secret (mot de passe, jeton) dans les dépôts : ils vont dans `secrets\` sur la clé.

Organisation de la clé :

```
D:  PortableGit  depot\              copie du dépôt public (scripts)
  journal\            copie du dépôt privé (logs, captures, pour-claude, reponses-claude)
  resultats\          résultats des scripts et journaux d'exécution (jamais envoyés)
  logs\               boîte d'envoi manuelle
  captures\           captures à envoyer
  pour-claude\        notes pour Claude à envoyer
  secrets\            token_logs.txt + depot_logs.txt
  lancer.bat
  mettre-a-jour.bat
  envoyer-logs.bat
```

Rôle des trois fichiers :

| Fichier | Rôle |
|---|---|
| `mettre-a-jour.bat` | **Reçoit** les scripts (`depot\`) et, si le jeton est présent, le dépôt privé (`journal\`). Met à jour `lancer.bat` et `envoyer-logs.bat`. |
| `lancer.bat` | Propose la mise à jour (Non par défaut après 5 s), puis ouvre le menu. À lancer **en administrateur**. |
| `envoyer-logs.bat` | **Envoie** `logs\`, `captures\` et `pour-claude\` vers le dépôt privé. |

---

## 2. Utilisation de la boîte à outils

```bat
lancer.bat                                 :: menu
lancer.bat /liste                          :: tout ce qui est disponible
lancer.bat /aide                           :: mode d'emploi
lancer.bat /mises-a-jour couper            :: exécution directe
lancer.bat /reseau ipconfig /mises-a-jour etat
lancer.bat /deploiement salle-A /arret     :: s'arrête à la première erreur
```

Outils disponibles :

| Catégorie | Scripts |
|---|---|
| `deploiement` | `salle-A` (exemple) |
| `imprimantes` | `exemple-imprimante-reseau` (modèle) |
| `mises-a-jour` | `couper`, `reactiver`, `etat` |
| `reseau` | `ipconfig`, `ipconfig-fichier`, `ping-google` (8.8.8.8), `ping-libre` |

Où vont les fichiers :

- Résultats des scripts (ex. `ipconfig-fichier`) : `D:\resultats\` — **jamais envoyés**.
- Journaux d'exécution du menu : `D:\resultats\journaux\` — **jamais envoyés**.
- Pour envoyer un fichier : le **déplacer** dans `D:\logs\`, puis lancer `envoyer-logs.bat`.

Pilotes d'imprimante relevés sur le poste W050386 (09/12/2026) : `Xerox AltaLink C8170 V4 PS`, `RICOH IM C300 PCL 6`.

---

## 3. Git (sur le PC d'intervention ou avec Git portable)

```bat
git clone https://github.com/phaantome/d-ploiement
git pull
git add .
git commit -m "message"
git push
```

Avec Git portable sur la clé (chemin complet, Git n'est pas dans le PATH) :

```bat
D:\PortableGit\bin\git.exe -c safe.directory=* -C D:\depot log -1
```

Erreur **« detected dubious ownership »** : la clé (FAT32/exFAT) n'enregistre pas le propriétaire des dossiers.
Corrigé dans `mettre-a-jour.bat` avec l'option `-c safe.directory=*` (rien n'est modifié sur le poste).
À éviter sur les postes : `git config --global --add safe.directory D:/depot` (modifie la configuration du poste).

---

## 4. Vérifier le blocage de Windows Update

Script de la boîte à outils : **mises-a-jour → etat** (verdict BLOQUE / ACTIF / PARTIEL).

Interface graphique du Planificateur de tâches :

```
Windows + R  >  taskschd.msc  >  Bibliothèque  >  BoiteAOutils  >  CouperWindowsUpdate
```

État de la tâche planifiée :

```powershell
Get-ScheduledTask -TaskPath '\BoiteAOutils\' | Get-ScheduledTaskInfo |
  Select-Object TaskName, LastRunTime, LastTaskResult, NextRunTime
```

- `LastTaskResult` = 0 : dernière exécution réussie
- `LastTaskResult` = 267011 : la tâche n'a encore jamais tourné

Lancer la tâche immédiatement :

```powershell
Start-ScheduledTask -TaskPath '\BoiteAOutils\' -TaskName 'CouperWindowsUpdate'
```

État du service Windows Update (attendu quand bloqué : Stopped / Disabled) :

```powershell
Get-Service wuauserv | Select-Object Status, StartType
```

Test complet de la tâche (sur le poste de test) :

```powershell
Set-Service wuauserv -StartupType Manual; Start-Service wuauserv     # on réactive à la main
Start-ScheduledTask -TaskPath '\BoiteAOutils\' -TaskName 'CouperWindowsUpdate'
Get-Service wuauserv | Select-Object Status, StartType               # doit revenir à Stopped / Disabled
```

---

## 5. Dépannage : « Erreur rencontrée » après `reactiver`

À essayer **dans l'ordre**, en relançant « Rechercher des mises à jour » dans Paramètres après chaque étape.

### 5.1 Vérifier qu'aucune stratégie de blocage ne reste

```powershell
Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' -ErrorAction SilentlyContinue
Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU' -ErrorAction SilentlyContinue
```

Aucun affichage = aucune stratégie restante (résultat obtenu le 09/12/2026 : OK).
Si `WUServer` ou `UseWUServer` apparaît : relancer `reactiver`.

### 5.2 Redémarrer le poste

Windows Update peut garder en mémoire l'ancien serveur factice (`127.0.0.1`) jusqu'au redémarrage.

```powershell
Restart-Computer
```

### 5.3 Vérifier les services liés à Windows Update

```powershell
Get-Service wuauserv, bits, cryptsvc, UsoSvc | Select-Object Name, Status, StartType
```

`wuauserv` doit être en démarrage **Manual** (et non Disabled).

### 5.4 Réinitialiser le cache de Windows Update

```powershell
Stop-Service wuauserv, bits, cryptsvc -Force
Rename-Item C:\Windows\SoftwareDistribution SoftwareDistribution.old
Start-Service cryptsvc, bits, wuauserv
Get-Service wuauserv, bits, cryptsvc
```

Les trois services doivent être en **Running**. Windows recrée un dossier `SoftwareDistribution` neuf.
`SoftwareDistribution.old` peut être supprimé une fois les mises à jour faites.
La première recherche peut prendre plusieurs minutes.

Variante plus complète (réinitialise aussi le dossier des signatures, recréé automatiquement) :

```powershell
Stop-Service wuauserv, bits, cryptsvc -Force
Rename-Item C:\Windows\SoftwareDistribution SoftwareDistribution.old
Rename-Item C:\Windows\System32\catroot2 catroot2.old
Start-Service cryptsvc, bits, wuauserv
```

### 5.5 Lire le code et le détail de l'erreur

Derniers événements du client Windows Update :

```powershell
Get-WinEvent -LogName 'Microsoft-Windows-WindowsUpdateClient/Operational' -MaxEvents 20 |
  Format-Table TimeCreated, Id, Message -Wrap
```

Journal détaillé (crée `WindowsUpdate.log` sur le Bureau) :

```powershell
Get-WindowsUpdateLog
```

Noter le code de type `0x8024xxxx` affiché dans Paramètres ou dans ces journaux.

### 5.6 Vérifier le réseau

Proxy utilisé par Windows Update (fréquent en établissement scolaire) :

```bat
netsh winhttp show proxy
```

Accès aux serveurs Microsoft :

```powershell
Test-NetConnection -ComputerName update.microsoft.com -Port 443
```

`TcpTestSucceeded : True` attendu.

Date et heure du poste (une heure fausse fait échouer les connexions sécurisées) :

```powershell
Get-Date
```

### 5.7 Réparer les fichiers système

```bat
sfc /scannow
DISM /Online /Cleanup-Image /RestoreHealth
```

À lancer dans une invite de commandes administrateur. Peut prendre de 10 à 30 minutes.

---

## 6. Points d'attention

- Le blocage de Windows Update peut aussi bloquer la mise à jour des **signatures Microsoft Defender** et des **applications du Microsoft Store** : vérifier la date des signatures sur un poste après quelques jours.
- Sur **Windows Famille**, les stratégies (`NoAutoUpdate`, serveur factice) ne s'appliquent pas : seuls le service et la tâche planifiée agissent.
- Cycle de mise à jour du parc : `reactiver` sur le poste de test > mises à jour > tests des applications > si OK, sur le parc : `reactiver` > mises à jour > `couper`.
- Modifier les scripts **uniquement sur le PC d'intervention**, jamais sur la clé (la mise à jour de la clé efface les modifications locales).
- Après chaque **nouvelle image**, lancer `mises-a-jour → etat` sur un poste cloné : le verdict doit être **BLOQUE**.
- Ne pas supprimer `C:\ProgramData\BoiteAOutils\` du poste modèle : la tâche planifiée de blocage en a besoin.

---

## 7. Dépôt privé et envoi depuis la clé

Préparation (une fois) :

1. GitHub > Settings > Developer settings > Personal access tokens > **Fine-grained tokens** > Generate new token.
2. Repository access : **Only select repositories** > le dépôt privé uniquement.
3. Permissions > **Contents : Read and write** (Metadata en lecture seule s'ajoute seul).
4. Sur la clé, dans `D:\secrets\` :
   - `token_logs.txt` : le jeton, une seule ligne ;
   - `depot_logs.txt` : l'adresse du dépôt privé (`https://github.com/<compte>/<depot>.git`), une seule ligne.

Sécurité :

- Le jeton ne peut écrire que dans le dépôt privé : il ne peut pas modifier les scripts.
- Il n'est jamais enregistré sur les postes (`-c credential.helper=` dans les scripts).
- En cas de perte de la clé : **révoquer le jeton** sur GitHub.

---

## 8. Travailler avec Claude (dossier pour-claude)

- Déposer une note (`.txt`, `.md`, `.xlsx`, `.pdf`, image…) dans `D:\pour-claude\`, puis lancer `envoyer-logs.bat`.
- Écrire la demande **dans le fichier** (pas seulement dans son nom).
- Dans Claude, taper **`/lire-notes`** : Claude lit, résume et répond.
- Ce qui ne modifie rien (répondre, calculer, analyser, écrire un texte) est fait directement.
- Ce qui modifie quelque chose (créer un script, pousser, ranger) demande **toujours** une validation dans la conversation.
- Note commençant par **`CONFIANCE`** : Claude prépare tout et demande **une seule** validation pour l'ensemble.
- Les réponses sont enregistrées dans `reponses-claude/` du dépôt privé, et arrivent sur la clé dans `D:\journal\reponses-claude\` avec `mettre-a-jour.bat`.
- Les notes traitées sont rangées dans `pour-claude/traite/`.
- Claude ne voit pas le poste en direct : il ne travaille que sur ce qui a été envoyé.

---

## 9. Revenir à une version précédente

Chaque `push` est une version. Historique : page GitHub du dépôt > Commits.

```bat
:: Utiliser une ancienne version sur la clé seulement (jusqu'au prochain mettre-a-jour)
D:\PortableGit\bin\git.exe -c safe.directory=* -C D:\depot reset --hard <numero-du-commit>
```

Pour annuler une modification pour toutes les clés, demander à Claude un « revert » du commit concerné.
