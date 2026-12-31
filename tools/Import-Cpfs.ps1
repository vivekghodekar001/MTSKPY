param([Parameter(Mandatory)][string[]]$Cpf)
$ErrorActionPreference='Stop'
$root=Join-Path $env:LOCALAPPDATA 'RenewableEnergyDesktop'
$idx=Join-Path $root 'index.tsv'
$bak=Join-Path $root ("index-backup-"+(Get-Date -Format 'yyyyMMdd-HHmmss'))
Copy-Item $idx $bak -Force
$have=Get-Content $idx
$added=0
foreach ($c in $Cpf) {
  $c=$c.Trim()
  if ($c -notmatch '^\d{8}$') { Write-Warning "skip (not 8 digits): $c"; continue }
  if ($have -match "^$c`t") { Write-Host "already present: $c"; continue }
  "$c`t$c" | Add-Content $idx
  $added++
}
Write-Host "Added $added cpf(s). Backup: $bak"
Write-Host 'Now open the app and run Diagnostics -> Reload index so the pairs are written back from the store.'