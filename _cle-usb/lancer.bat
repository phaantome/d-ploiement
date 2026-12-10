@echo off
rem ================================================================
rem  lancer.bat - a la racine de la cle USB
rem    lancer.bat                       menu
rem    lancer.bat /mises-a-jour couper  execution directe
rem    lancer.bat /liste  ou  /aide
rem  Clic droit > Executer en tant qu'administrateur.
rem
rem  Les scripts NE sont PAS mis a jour automatiquement :
rem  le script propose la mise a jour (O/N, Non par defaut apres 5 s).
rem  Pour seulement mettre a jour la cle : mettre-a-jour.bat
rem ================================================================

set GIT=%~dp0PortableGit\bin\git.exe
set DEPOT=%~dp0depot

rem --- Premiere utilisation : pas encore de scripts sur la cle ---
if exist "%DEPOT%\.git" goto :demander
echo Aucun script sur la cle : telechargement...
call "%~dp0mettre-a-jour.bat" sanspause
if not exist "%DEPOT%\.git" goto :erreur
goto :lancer

rem --- Proposer la mise a jour ---
:demander
choice /C ON /T 5 /D N /M "Mettre a jour les scripts depuis GitHub (Non dans 5 s)"
if errorlevel 2 goto :lancer
call "%~dp0mettre-a-jour.bat" sanspause

rem --- Ouvrir la boite a outils ---
:lancer
rem Tout ce que produisent les scripts va dans resultats\ (jamais envoye
rem automatiquement). Pour envoyer un fichier : le deplacer dans logs\
rem puis lancer envoyer-logs.bat.
powershell -NoProfile -ExecutionPolicy Bypass -File "%DEPOT%\outils.ps1" /logs "%~dp0resultats\journaux" /resultats "%~dp0resultats" %*
set CODE=%errorlevel%
pause
exit /b %CODE%

:erreur
echo ERREUR : impossible de telecharger les scripts (reseau ?).
pause
exit /b 1
