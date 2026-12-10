@echo off
rem ================================================================
rem  mettre-a-jour.bat - a la racine de la cle USB
rem  Copie sur la cle la derniere version des scripts de GitHub.
rem  La copie de la cle devient IDENTIQUE a GitHub : une modification
rem  faite directement sur la cle est effacee. Modifiez les scripts
rem  sur votre PC d'intervention, puis faites un push.
rem ================================================================

set GIT=%~dp0PortableGit\bin\git.exe
set DEPOT=%~dp0depot
set URL=https://github.com/phaantome/d-ploiement
set BRANCHE=main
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

:fin
if /I not "%~1"=="sanspause" pause
