@echo off
setlocal
cd /d "%~dp0.."
if exist "java\bin\java.exe" if exist "java\bin\javaw.exe" (
 echo A local Java runtime already exists. No changes made.
 pause
 exit /b 0
)
if exist "java" (
 echo A java folder already exists but appears incomplete. Rename it before retrying.
 pause
 exit /b 1
)
choice /C YN /M "Download Eclipse Temurin 8 x64 JRE from Adoptium"
if errorlevel 2 exit /b 2
powershell.exe -NoProfile -Command ^
 "$ErrorActionPreference='Stop'; $ProgressPreference='SilentlyContinue'; [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12;" ^
 "$root=(Get-Location).Path; $tmp=Join-Path $root ('MinecraftJava-'+[guid]::NewGuid());" ^
 "try { New-Item -ItemType Directory -Path $tmp | Out-Null;" ^
 "$api='https://api.adoptium.net/v3/assets/latest/8/hotspot?architecture=x64'+[char]38+'image_type=jre'+[char]38+'os=windows'+[char]38+'vendor=eclipse';" ^
 "$asset=@(Invoke-RestMethod -Uri $api)[0]; $pkg=$asset.binary.package; if (-not $pkg.link -or $pkg.checksum -notmatch '^[a-fA-F0-9]{64}$') { throw 'Invalid release metadata' };" ^
 "Write-Host ('Downloading '+$asset.release_name); $zip=Join-Path $tmp 'java.zip'; Invoke-WebRequest -UseBasicParsing -Uri $pkg.link -OutFile $zip;" ^
 "if ((Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ne $pkg.checksum) { throw 'SHA-256 mismatch' }; Write-Host 'SHA-256 verified.';" ^
 "$out=Join-Path $tmp 'extracted'; Expand-Archive -LiteralPath $zip -DestinationPath $out; $dirs=@(Get-ChildItem -LiteralPath $out -Directory); if ($dirs.Count -ne 1) { throw 'Unexpected archive layout' };" ^
 "$j=$dirs[0].FullName; if (!(Test-Path (Join-Path $j 'bin\java.exe')) -or !(Test-Path (Join-Path $j 'bin\javaw.exe'))) { throw 'Java executables missing' };" ^
 "& (Join-Path $j 'bin\java.exe') -version; if ($LASTEXITCODE -ne 0) { throw 'Java failed to start' };" ^
 "$dest=Join-Path $root 'java'; if (Test-Path -LiteralPath $dest) { throw 'Java destination already exists' }; Move-Item -LiteralPath $j -Destination $dest; Write-Host 'Local Java installation complete.';" ^
 "} catch { Write-Host $_ -ForegroundColor Red; exit 1 } finally { if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue } }"
if errorlevel 1 (
 echo Java installation failed.
 pause
 exit /b 1
)
pause
exit /b 0
