# Description : Affiche la configuration reseau (resume + ipconfig /all)
param($Contexte)

Write-Host "=== Resume des cartes reseau actives ===" -ForegroundColor Cyan
Get-NetIPConfiguration | Where-Object { $_.NetAdapter.Status -eq 'Up' } | ForEach-Object {
    Write-Host ""
    Write-Host "Carte       : $($_.InterfaceAlias)"
    Write-Host "Adresse MAC : $($_.NetAdapter.MacAddress)"
    Write-Host "IPv4        : $(($_.IPv4Address | ForEach-Object { "$($_.IPAddress)/$($_.PrefixLength)" }) -join ', ')"
    Write-Host "Passerelle  : $(($_.IPv4DefaultGateway | ForEach-Object { $_.NextHop }) -join ', ')"
    Write-Host "DNS         : $(($_.DNSServer | Where-Object AddressFamily -eq 2 | ForEach-Object { $_.ServerAddresses }) -join ', ')"
}

Write-Host ""
Write-Host "=== ipconfig /all ===" -ForegroundColor Cyan
ipconfig /all | Out-Host
