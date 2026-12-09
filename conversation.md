# Conversation : boîte à outils sur clé USB et Windows Update

Résumé de la conversation avec Claude (décembre 2026) et **toutes les commandes proposées**, classées par sujet.
Les commandes PowerShell se lancent dans **PowerShell en administrateur**, sauf mention contraire.

---

## 1. Principe retenu

- Les scripts sont écrits et modifiés sur le **PC d'intervention**, puis envoyés sur GitHub (`git push`).
- La **clé USB** contient Git portable, `lancer.bat`, `mettre-a-jour.bat` et une copie du dépôt (`depot\`).
- `mettre-a-jour.bat` : copie sur la clé la dernière version de GitHub (la clé devient identique à GitHub).
- `lancer.bat` : propose la mise à jour (Non par défaut après 5 s), puis ouvre le menu de la boîte à outils (`outils.ps1`).
- Chaque **dossier** du dépôt est une catégorie du menu, chaque `.ps1` est un script, chaque sous-dossier est une séquence.
- Les dossiers commençant par `_` sont cachés du menu (`_cle-usb`).
- Aucun secret (mot de passe, clé, jeton) dans le dépôt : ils vont dans `secrets\` sur la clé.

Organisation de la clé :

```
D:\
  PortableGit\
  depot\              copie du dépôt GitHub
  logs\               journaux de chaque exécution
  lancer.bat
  mettre-a-jour.bat
```

---

## 2. Utilisation de la boîte à outils

```bat
lancer.bat                                 :: menu
lancer.bat /liste                          :: tout ce qui est disponible
lancer.bat /aide                           :: mode d'emploi
lancer.bat /mises-a-jour couper            :: exécution directe
lancer.bat /mises-a-jour couper /imprimantes exemple-imprimante-reseau
lancer.bat /deploiement salle-A /arret     :: s'arrête à la première erreur
```

Toujours lancer en **administrateur** (clic droit > Exécuter en tant qu'administrateur).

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
