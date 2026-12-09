@echo off
rem ================================================================
rem  lancer.bat - a la racine de la cle USB
rem    lancer.bat                       menu
rem    lancer.bat /mises-a-jour couper  execution directe
rem    lancer.bat /liste  ou  /aide
rem  Clic droit > Executer en tant qu'administrateur.
rem ================================================================

set GIT=%~dp0PortableGit\bin\git.exe
set DEPOT=%~dp0depot
set URL=https://github.com/phaantome/d-ploiement

rem --- 1. Recuperer la derniere version des scripts ---
if exist "%DEPOT%\.git" (
  "%GIT%" -C "%DEPOT%" pull
) else (
  "%GIT%" clone %URL% "%DEPOT%"
)
if errorlevel 1 echo Pas de reseau : derniere version presente sur la cle utilisee.

rem --- 2. Ouvrir la boite a outils avec les parametres recus ---
powershell -NoProfile -ExecutionPolicy Bypass -File "%DEPOT%\outils.ps1" /logs "%~dp0logs" %*
set CODE=%errorlevel%

pause
exit /b %CODE%
