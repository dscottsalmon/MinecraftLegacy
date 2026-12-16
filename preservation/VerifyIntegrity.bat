@echo off
setlocal
cd /d "%~dp0.."
title Minecraft Legacy - File Integrity Verification

powershell.exe -NoProfile -Command ^
    "$ErrorActionPreference = 'Stop';" ^
    "$passed = 0; $failed = 0; $missing = 0;" ^
    "Write-Host 'MINECRAFT LEGACY - INTEGRITY VERIFICATION' -ForegroundColor Cyan;" ^
    "Write-Host '----------------------------------------';" ^
    "Write-Host '';" ^
    "if (-not (Test-Path '.\Preservation\Checksums.txt')) { Write-Host 'Checksum manifest not found.' -ForegroundColor Red; exit 1 };" ^
    "Get-Content '.\Preservation\Checksums.txt' | ForEach-Object {" ^
    "    if ($_ -match '^([A-Fa-f0-9]{64})  (.+)$') {" ^
    "        $expected = $Matches[1]; $file = $Matches[2];" ^
    "        if (-not (Test-Path -LiteralPath $file -PathType Leaf)) {" ^
    "            Write-Host ('MISSING: ' + $file) -ForegroundColor Yellow; $missing++;" ^
    "        } elseif ((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $expected) {" ^
    "            Write-Host ('MODIFIED: ' + $file) -ForegroundColor Red; $failed++;" ^
    "        } else {" ^
    "            Write-Host ('OK: ' + $file) -ForegroundColor Green; $passed++;" ^
    "        }" ^
    "    } elseif ($_.Trim()) { Write-Host 'Invalid checksum entry.' -ForegroundColor Red; $failed++ }" ^
    "};" ^
    "Write-Host '';" ^
    "Write-Host '----------------------------------------';" ^
    "Write-Host ('Verified: ' + $passed) -ForegroundColor Green;" ^
    "Write-Host ('Modified: ' + $failed) -ForegroundColor Red;" ^
    "Write-Host ('Missing:  ' + $missing) -ForegroundColor Yellow;" ^
    "Write-Host '';" ^
    "if ($failed -eq 0 -and $missing -eq 0 -and $passed -gt 0) {" ^
    "    Write-Host 'INTEGRITY CHECK PASSED' -ForegroundColor Green; exit 0;" ^
    "} else {" ^
    "    Write-Host 'INTEGRITY CHECK FAILED' -ForegroundColor Red; exit 1;" ^
    "}"

set "result=%errorlevel%"
pause
exit /b %result%