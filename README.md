# MSKPY Windows — .NET 10 architecture migration

Status: current source 0.9.51. The app is a WPF linestaff-inspection client with a local SQLite store, harvested application lists, inspection editing, and the production `upload-survey` submission flow. The wire protocol is frozen from the Android app; treat live submission as a production action and use dry runs unless a live submit is explicitly approved.

Read `docs/ARCHITECTURE.md`, `docs/FEATURE-PARITY.md`, `docs/BACKEND-MAP.md`, and `docs/VALIDATION.md` before treating any feature as complete.

## Install on another PC

### Easiest: portable zip (no Git, no SDK)

1. On the main PC, build and publish the latest source (below), then zip `C:\temp\mskpy-portable` as `MSKPY-Windows-<version>.zip`.
2. On the other PC, unzip it to a folder such as `C:\temp\mskpy-portable`.
3. Run `Setup.cmd` in that folder.
4. Confirm the app title shows the expected version before using it.

GitHub holds the source code. It does not hold a ready-to-run app zip, and it does not carry the local installer list or inspection data.

### From source with GitHub

Install Git and the .NET 10 SDK first. If `git` says "not recognized", Git is not installed or PowerShell was opened before the install finished; install Git, close PowerShell, and open it again.

```powershell
winget install --id Git.Git -e --source winget
winget install --id Microsoft.DotNet.SDK.10 -e --source winget
```

If `winget` is unavailable, install Git for Windows from git-scm.com and install .NET 10 into your user folder:

```powershell
Invoke-WebRequest https://dot.net/v1/dotnet-install.ps1 -OutFile dotnet-install.ps1
.\dotnet-install.ps1 -Channel 10.0 -InstallDir "$env:USERPROFILE\dotnet10"
```

Then clone and build:

```powershell
cd $env:USERPROFILE
git clone https://github.com/vivekghodekar001/MTSKPY.git
cd MTSKPY
git log -1 --oneline
dotnet --list-sdks
```

`git log -1 --oneline` must show the latest commit. `dotnet --list-sdks` must show a 10.0.4xx SDK. If `dotnet` is not recognized but you used the user-folder install, set `$dotnet = "$env:USERPROFILE\dotnet10\dotnet.exe"` and use `& $dotnet` in place of `dotnet` below.

```powershell
dotnet build Mskpy.sln -c Release
dotnet run --project tests\Compatibility -c Release
dotnet run --project tests\Transport -c Release
dotnet run --project tests\ViewModels -c Release
dotnet run --project tests\Jsr -c Release
dotnet run --project tests\Exif -c Release
dotnet run --project tests\UiRegression -c Release -- ..\qa-net10
dotnet publish src\Presentation -c Release -p:PublishProfile=FolderSelfContained
robocopy artifacts\publish-portable C:\temp\mskpy-portable /MIR
C:\temp\mskpy-portable\Setup.cmd
```

Run every command from inside the cloned `MTSKPY` folder. If `cd MTSKPY` says the path does not exist, the clone failed earlier; fix the Git install first and clone again. If build or any test fails, stop and fix that error before publishing or zipping.

## Installer list and local data

The installer list is universal inside the app: an installer added in any inspection appears for every customer on that PC. The list and inspection data are stored locally in `%LOCALAPPDATA%\RenewableEnergyDesktop\inspection-store.db`; GitHub does not sync them between PCs. A fresh PC starts with an empty installer list until installers are added there.

To carry existing data to another PC, close MSKPY-Windows on both PCs, back up the destination `inspection-store.db`, then copy the source `inspection-store.db` into the destination `%LOCALAPPDATA%\RenewableEnergyDesktop\` folder. Back up `%LOCALAPPDATA%\RenewableEnergyDesktop\inspection-store.db` before migrations or acceptance runs that write to the store.

This project preserves the original backend and previously implemented request formats. It includes the SQLite inspection store and the production submission flow.

---

## Install on another PC

**Unofficial reconstruction. Not affiliated with MSEDCL. Submitting live inspections is at your own risk.**

Requirements: Windows 10/11 x64. No .NET runtime needed - the download is self-contained.

1. Download `MSKPY-0.9.54-win-x64.zip` from the Releases page and extract the whole folder.
2. Keep the whole folder together - the exe needs the DLLs beside it.
3. First run: Windows SmartScreen shows "Windows Protected your PC". Click **More info** then **Run anyway**. The exe is unsigned.
4. `seed\index.tsv` ships with the zip so the consumer index works immediately. The record store still fills from the harvester and takes hours - an empty list on day one is expected, not a bug.
5. Each machine keeps its own database under `%LOCALAPPDATA%\RenewableEnergyDesktop\`. Nothing syncs between PCs except what the server holds.

### If a record shows "Stale record"

Click **Reload and keep my photos**. Your photos, both signatures, GPS and remarks survive; the form re-reads the current server version. Do not re-enter from scratch.

### If a record will not open

```
powershell -File tools\Repair-Record.ps1 -ConsumerNumber MT4421700853840
```

A backup is written to `%LOCALAPPDATA%\RenewableEnergyDesktop\backup-*` before anything is touched.

### Build from source

Needs the .NET 10 SDK. `dotnet build Mskpy.sln -c Release` from the repo root.

**Always download from https://github.com/vivekghodekar001/MTSKPY/releases/latest - that link always serves the newest build.**

---

## A customer that does not appear

A record can only be cached if the CPF list of some officer carries it. A number assigned to an officer the harvester has never walked is invisible to the app.

**1. Search the number first.** If it opens, it is already in the store and belongs to another officer - submit it. Do not insert it, or you create a duplicate.

**2. If search misses, add it.** Close the app, then:

```powershell
powershell -File tools\Add-Record.ps1 -ConsumerNumber MT4422201188230 -Name "SANTOSH APPA SATPUTE" -Vendor "SRI SAVITR SOLAR PVT. LTD." -Village TAMBWA -Taluka KAIJ -District BEED -LoadHp 7.5
```

A backup is written to `%LOCALAPPDATA%\RenewableEnergyDesktop\backup-*` first. The vendor code is looked up from the vendor name; pass `-VendorCode` if it cannot be found. A whole village is one file and one command:

```powershell
powershell -File tools\Add-Record.ps1 -Csv customers.csv -Vendor "SRI SAVITR SOLAR PVT. LTD." -Village TAMBWA -Taluka KAIJ -District BEED -LoadHp 7.5
```

`customers.csv` is `consumer_number,name`, one per line, header on the first line.

**3. Open the new record from the queue, not by search.** The tool sets `seen_cpfs` to your own login so the row lands in My pending. Without that it is search-only.

**4. If a whole batch of an officer is missing**, add their CPF to the walk list instead of inserting one record at a time:

```powershell
powershell -File tools\Import-Cpfs.ps1 -Cpf 02143607,02088681
```

Then run Diagnostics -> Reload index so the pairs survive a rebuild.

An accepted record (status 3) stays out of My pending by design. That is not a disappearance.
