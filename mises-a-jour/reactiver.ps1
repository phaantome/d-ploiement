# Description : Reactive les mises a jour automatiques de Windows
param($Contexte)

$cle = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'
if (Test-Path $cle) {
    Remove-ItemProperty -Path $cle -Name 'NoAutoUpdate' -ErrorAction SilentlyContinue
}

Set-Service   -Name wuauserv -StartupType Manual
Start-Service -Name wuauserv

Write-Host "Mises a jour automatiques reactivees."
