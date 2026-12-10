@echo off
setlocal EnableDelayedExpansion
rem ================================================================
rem  mettre-a-jour.bat - a la racine de la cle USB
rem  Recoit sur la cle :
rem    - la derniere version des scripts (depot public)      -> depot\
rem    - si le jeton est present dans secrets\, le contenu du
rem      depot prive (notes pour-claude, logs, captures)     -> journal\
rem  Copie sur la cle la derniere version des scripts de GitHub.
rem  La copie de la cle devient IDENTIQUE a GitHub : une modification
rem  faite directement sur la cle est effacee. Modifiez les scripts
rem  sur votre PC d'intervention, puis faites un push.
rem ================================================================

set GIT=%~dp0PortableGit\bin\git.exe
set DEPOT=%~dp0depot
set URL=https://github.com/phaantome/d-ploiement
set BRANCHE=main
set "JOURNAL=%~dp0journal"
rem La cle (FAT32/exFAT) n'enregistre pas de proprietaire : Git refuse le
rem depot ("dubious ownership"). Cette option l'autorise pour cette
rem commande uniquement, sans rien modifier sur le poste.
set GITOPT=-c safe.directory=*

if not exist "%GIT%" (
  echo ERREUR : Git portable introuvable : %GIT%
  goto :fin
)

if exist "%DEPOT%\.git" goto :maj

echo Premier telechargement des scripts...
"%GIT%" %GITOPT% clone --branch %BRANCHE% %URL% "%DEPOT%"
if errorlevel 1 (
  echo ECHEC du telechargement ^(reseau ?^).
  goto :fin
)
goto :version

:maj
echo Mise a jour des scripts...
"%GIT%" %GITOPT% -C "%DEPOT%" fetch origin %BRANCHE%
if errorlevel 1 (
  echo ECHEC de la mise a jour : la version de la cle est conservee.
  goto :version
)
"%GIT%" %GITOPT% -C "%DEPOT%" reset --hard origin/%BRANCHE%

rem --- Mettre a jour les outils de la cle (lancer.bat, envoyer-logs.bat) ---
rem Pas quand on est appele par lancer.bat : il est en cours d'execution
rem et ne doit pas etre remplace pendant qu'il tourne.
if /I "%~1"=="sanspause" goto :version
for %%F in (lancer.bat envoyer-logs.bat) do (
  if exist "%DEPOT%\_cle-usb\%%F" copy /Y "%DEPOT%\_cle-usb\%%F" "%~dp0%%F" >nul
)
echo Outils de la cle mis a jour : lancer.bat, envoyer-logs.bat
if exist "%DEPOT%\_cle-usb\mettre-a-jour.bat" fc /b "%DEPOT%\_cle-usb\mettre-a-jour.bat" "%~f0" >nul
if errorlevel 1 echo NOTE : une nouvelle version de mettre-a-jour.bat existe dans depot\_cle-usb : copiez-la a la racine de la cle.

:version
"%GIT%" %GITOPT% -C "%DEPOT%" log -1 --date=format:%%d/%%m/%%Y --format="Version sur la cle : %%h - %%s (%%cd)"

rem ================================================================
rem  Depot prive (seulement si secrets\token_logs.txt et depot_logs.txt existent)
rem ================================================================
if not exist "%~dp0secrets\token_logs.txt" goto :fin
if not exist "%~dp0secrets\depot_logs.txt" goto :fin
set /p TOKEN=<"%~dp0secrets\token_logs.txt"
set /p URLLOGS=<"%~dp0secrets\depot_logs.txt"
set "URLAUTH=!URLLOGS:https://=https://x-access-token:%TOKEN%@!"
set GIT_TERMINAL_PROMPT=0
set GITPRIV=%GITOPT% -c credential.helper= -c user.name=CleUSB -c user.email=cle-usb@local
echo.
echo Reception du depot prive...
if exist "%JOURNAL%\.git" goto :privemaj
"%GIT%" %GITPRIV% clone -q "!URLAUTH!" "%JOURNAL%"
if errorlevel 1 goto :priveechec
rem On retire le jeton de la configuration enregistree
"%GIT%" %GITPRIV% -C "%JOURNAL%" remote set-url origin "%URLLOGS%"
goto :priveok

:privemaj
"%GIT%" %GITPRIV% -C "%JOURNAL%" pull -q --rebase "!URLAUTH!" %BRANCHE%
if errorlevel 1 goto :priveechecmaj

:priveok
echo Depot prive a jour dans journal\ (notes pour-claude, logs, captures).
goto :fin

:priveechecmaj
"%GIT%" %GITPRIV% -C "%JOURNAL%" rebase --abort >nul 2>&1
:priveechec
echo ECHEC de la reception du depot prive : journal\ est conserve tel quel.
echo Causes possibles : pas de reseau, jeton expire, adresse du depot incorrecte.

:fin
endlocal
if /I not "%~1"=="sanspause" pause
