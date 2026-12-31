param([Parameter(Mandatory)][string[]]$Cpf)
$ErrorActionPreference='Stop'
$root=Join-Path $env:LOCALAPPDATA 'RenewableEnergyDesktop'
$idx=Join-Path $root 'index.tsv'
$flat=@()
foreach ($e in $Cpf) { foreach ($p in ($e -split '[,\s]+')) { if ($p) { $flat+=$p } } }
$bak=Join-Path $root ("index-backup-"+(Get-Date -Format 'yyyyMMdd-HHmmss'))
Copy-Item $idx $bak -Force
$haveSet=@{}
foreach ($l in Get-Content $idx) { $f=($l -split "`t")[0]; if ($f) { $haveSet[$f]=$true } }
$added=0
foreach ($c in $flat) {
  if ($c -notmatch '^\d{8}$') { Write-Warning "skip: $c"; continue }
  if ($haveSet.ContainsKey($c)) { Write-Host "present: $c"; continue }
  "$c`t$c" | Add-Content $idx
  $haveSet[$c]=$true
  $added++
}
Write-Host "Added $added of $($flat.Count). Backup: $bak"
Write-Host 'Now open the app and run Diagnostics -> Reload index.'