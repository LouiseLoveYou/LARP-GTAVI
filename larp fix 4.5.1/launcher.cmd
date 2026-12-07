@echo off
setlocal
set "SCRIPT=%~dp0bin\launcher.ps1"

if not exist "%SCRIPT%" (
    echo [ERREUR] Fichier introuvable : "%SCRIPT%"
    echo Copiez launcher.cmd et le dossier bin\ dans votre dossier Larp principal.
    pause
    exit /b 1
)

start "" powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File "%SCRIPT%" %*
exit /b 0
