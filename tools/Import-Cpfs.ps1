param([string[]]$Cpf,[string]$ListFile)
$ErrorActionPreference='Stop'
$root=Join-Path $env:LOCALAPPDATA 'RenewableEnergyDesktop'
$idx=Join-Path $root 'index.tsv'
$flat=@()
if ($ListFile) { $flat += (Get-Content $ListFile | Where-Object { $_ }) }
foreach ($e in $Cpf) { foreach ($p in ($e -split '[,\s]+')) { if ($p) { $flat+=$p } } }
$bak=Join-Path $root ("index-backup-"+(Get-Date -Format 'yyyyMMdd-HHmmss'))
Copy-Item $idx $bak -Force
$walk=@{}
foreach ($l in Get-Content $idx) { $p=($l -split "`t"); if ($p.Count -ge 2 -and $p[1]) { $walk[$p[1]]=$true } }
"walk list before: $($walk.Count)"
$added=0
foreach ($c in $flat) {
  $c=($c.Trim()).PadLeft(8,'0')
  if ($c -notmatch '^\d{8}$') { Write-Warning "skip: $c"; continue }
  if ($walk.ContainsKey($c)) { continue }
  "$c`t$c" | Add-Content $idx
  $walk[$c]=$true
  $added++
}
"added: $added"
"walk list after: $($walk.Count)"
Write-Host "Backup: $bak"
Write-Host 'Now open the app and run Diagnostics -> Reload index.'