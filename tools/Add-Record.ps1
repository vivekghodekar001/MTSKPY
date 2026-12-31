param(
[string[]]$ConsumerNumber,
[string]$Csv,
[string]$Name,
[string]$SeenAs,
[Parameter(Mandatory)][string]$Vendor,
[string]$Village,[string]$Taluka,[string]$District,
[string]$VendorCode,[string]$LoadHp='3'
)
$ErrorActionPreference='Stop'
$root=Join-Path $env:LOCALAPPDATA 'RenewableEnergyDesktop'
$db=Join-Path $root 'inspection-store.db'
$sqlite=(Get-Command sqlite3.exe).Source
$rows=@()
$flat=@()
foreach ($e in $ConsumerNumber) { foreach ($p in ($e -split '[,\s]+')) { if ($p) { $flat+=$p } } }
if ($Csv) {
$lines=Get-Content $Csv
for ($i=1; $i -lt $lines.Count; $i++) {
$parts=$lines[$i] -split ','
if (-not $parts[0].Trim()) { continue }
$nm=''
if ($parts.Count -ge 2) { $nm=$parts[1].Trim() }
$rows+=@{ cn=$parts[0].Trim(); n=$nm }
}
}
if ($flat.Count -eq 1) { $rows+=@{ cn=$flat[0]; n=$Name } }
else { foreach ($c in $flat) { $rows+=@{ cn=$c; n='' } } }
if ($rows.Count -eq 0) { throw 'Pass -ConsumerNumber or -Csv.' }
foreach ($r in $rows) { if (-not $r.cn) { throw 'A row has an empty consumer number.' } }
if (-not $SeenAs) {
$hit=(Select-String -Path (Join-Path $root 'login.log') -Pattern 'signed in as (\d{8})' -ErrorAction SilentlyContinue | Select-Object -Last 1)
if ($hit) { $SeenAs=$hit.Matches[0].Groups[1].Value }
}
if (-not $SeenAs) { throw 'No login id found. Pass -SeenAs.' }
Write-Host "seen as: $SeenAs"
Get-Process MSKPY-Windows -EA SilentlyContinue | Stop-Process -Force
Start-Sleep 2
$bak=Join-Path $root ("backup-"+(Get-Date -Format 'yyyyMMdd-HHmmss'))
New-Item -ItemType Directory $bak -Force | Out-Null
Copy-Item "$db*" $bak -Force
if (-not $VendorCode) { $VendorCode=(& $sqlite $db "SELECT vendor_code FROM inspection_records WHERE json_extract(original_json,'$.vendor_name') LIKE '%$Vendor%' AND vendor_code<>'' LIMIT 1;") }
if (-not $VendorCode) { throw "No vendor_code for '$Vendor'. Pass -VendorCode." }
$cpf=(& $sqlite $db "SELECT cpf_no FROM record_cpfs WHERE cpf_no<>'' LIMIT 1;")
$now=(Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ss.fffffffZ')
foreach ($r in $rows) {
& $sqlite $db "INSERT OR IGNORE INTO inspection_records (consumer_number,cpf_no,vendor_code,consumer_name,is_first_time,status,original_json,updated_at,seen_cpfs) SELECT '$($r.cn)','$cpf','$VendorCode','$($r.n)',0,0,original_json,'$now','$SeenAs' FROM inspection_records LIMIT 1;"
& $sqlite $db "UPDATE inspection_records SET seen_cpfs='$SeenAs', original_json=json_set(original_json,'$.consumer_number','$($r.cn)','$.consumer_name','$($r.n)','$.village_name_c','$Village','$.tahsil_name_c','$Taluka','$.district_name_c','$District','$.vendor_name','$Vendor','$.vendor_code','$VendorCode','$.pump_load','$LoadHp','$.pump_load_1','$LoadHp') WHERE consumer_number='$($r.cn)';"
& $sqlite $db "INSERT OR IGNORE INTO record_cpfs (consumer_number,cpf_no,first_seen_at) VALUES ('$($r.cn)','$cpf','$now');"
"$($r.cn)`t$cpf" | Add-Content (Join-Path $root 'index.tsv')
Write-Host "added $($r.cn)"
}
& $sqlite $db "PRAGMA wal_checkpoint(TRUNCATE);"
Write-Host "Backup: $bak"