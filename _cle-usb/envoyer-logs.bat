@echo off
setlocal EnableDelayedExpansion
rem ================================================================
rem  envoyer-logs.bat - a la racine de la cle USB
rem  ENVOIE vers le depot GitHub PRIVE :
rem    D:\logs, D:\captures et D:\pour-claude (notes pour Claude)
rem  Pour RECEVOIR le contenu du depot prive : mettre-a-jour.bat
rem  D:\logs est une boite d'envoi : seuls les fichiers que vous y
rem  deposez partent. Les resultats des scripts (D:\resultats) ne sont
rem  jamais envoyes automatiquement.
rem
rem  A preparer une seule fois sur la cle :
rem    secrets\token_logs.txt  : le jeton GitHub (une seule ligne)
rem                              limite au depot prive, "Contents: Read and write"
rem    secrets\depot_logs.txt  : l'adresse du depot prive (une seule ligne)
rem                              ex: https://github.com/phaantome/mon-depot-prive.git
rem
rem  Fonctionnement :
rem    - les fichiers de logs\, captures\ et pour-claude\ sont DEPLACES dans journal\
rem      (copie locale du depot prive sur la cle), puis envoyes ;
rem    - sans reseau, ils restent dans journal\ et partent au prochain envoi ;
rem    - le jeton n'est jamais enregistre sur le poste.
rem ================================================================

set "CLE=%~dp0"
set "GIT=%CLE%PortableGit\bin\git.exe"
set "JOURNAL=%CLE%journal"
set "BRANCHE=main"
set "FTOKEN=%CLE%secrets\token_logs.txt"
set "FURL=%CLE%secrets\depot_logs.txt"

rem Ne jamais demander de mot de passe et ne rien memoriser sur le poste
set GIT_TERMINAL_PROMPT=0
set GITOPT=-c safe.directory=* -c credential.helper= -c user.name=CleUSB -c user.email=cle-usb@local

rem --- 1. Verifications ---
if not exist "%GIT%" (
  echo ERREUR : Git portable introuvable : %GIT%
  goto :fin
)
if not exist "%FTOKEN%" (
  echo ERREUR : fichier manquant : %FTOKEN%
  goto :fin
)
if not exist "%FURL%" (
  echo ERREUR : fichier manquant : %FURL%
  goto :fin
)
set /p TOKEN=<"%FTOKEN%"
set /p URLLOGS=<"%FURL%"
set "URLAUTH=!URLLOGS:https://=https://x-access-token:%TOKEN%@!"

rem --- 2. Premiere utilisation : copie locale du depot prive ---
if exist "%JOURNAL%\.git" goto :ranger
echo Premiere utilisation : preparation du dossier journal...
"%GIT%" %GITOPT% clone -q "!URLAUTH!" "%JOURNAL%"
if errorlevel 1 goto :echecclone
rem On retire le jeton de la configuration enregistree
"%GIT%" %GITOPT% -C "%JOURNAL%" remote set-url origin "%URLLOGS%"

rem --- 3. Ranger les nouveaux fichiers dans journal\ ---
:ranger
if not exist "%JOURNAL%\logs" mkdir "%JOURNAL%\logs"
if not exist "%JOURNAL%\captures" mkdir "%JOURNAL%\captures"
if exist "%CLE%logs" robocopy "%CLE%logs" "%JOURNAL%\logs" /E /MOV /NJH /NJS /NFL /NDL >nul
if exist "%CLE%captures" robocopy "%CLE%captures" "%JOURNAL%\captures" /E /MOV /NJH /NJS /NFL /NDL >nul
if not exist "%JOURNAL%\pour-claude" mkdir "%JOURNAL%\pour-claude"
if exist "%CLE%pour-claude" robocopy "%CLE%pour-claude" "%JOURNAL%\pour-claude" /E /MOV /NJH /NJS /NFL /NDL >nul
if not exist "%CLE%logs" mkdir "%CLE%logs"
if not exist "%CLE%captures" mkdir "%CLE%captures"
if not exist "%CLE%pour-claude" mkdir "%CLE%pour-claude"

rem --- 4. Enregistrer (commit) ---
"%GIT%" %GITOPT% -C "%JOURNAL%" add -A
"%GIT%" %GITOPT% -C "%JOURNAL%" diff --cached --quiet
if errorlevel 1 "%GIT%" %GITOPT% -C "%JOURNAL%" commit -q -m "Envoi depuis %COMPUTERNAME% le %date% %time:~0,5%"

rem --- 5. Recuperer les nouveautes avant d'envoyer (exige par Git) ---
echo Envoi vers le depot prive...
"%GIT%" %GITOPT% -C "%JOURNAL%" pull -q --rebase "!URLAUTH!" %BRANCHE% >nul 2>&1
if errorlevel 1 "%GIT%" %GITOPT% -C "%JOURNAL%" rebase --abort >nul 2>&1

"%GIT%" %GITOPT% -C "%JOURNAL%" rev-parse --verify -q HEAD >nul
if errorlevel 1 (
  echo Rien a envoyer.
  goto :fin
)

rem --- 6. Envoyer (push) ---
"%GIT%" %GITOPT% -C "%JOURNAL%" push -q "!URLAUTH!" HEAD:%BRANCHE%
if errorlevel 1 goto :echec
echo OK : logs, captures et notes pour Claude envoyes sur GitHub.
goto :fin

:echecclone
echo ERREUR : impossible de recuperer le depot prive.
echo Verifiez le reseau, le jeton (secrets\token_logs.txt) et l'adresse (secrets\depot_logs.txt).
goto :fin

:echec
echo ECHEC de l'envoi : les fichiers restent dans journal\ et partiront au prochain envoi.
echo Causes possibles : pas de reseau, jeton expire ou sans droit d'ecriture, adresse du depot incorrecte.

:fin
endlocal
if /I not "%~1"=="sanspause" pause
