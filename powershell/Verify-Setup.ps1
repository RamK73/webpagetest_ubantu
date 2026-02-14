Write-Host "Verifying WebPageTest PowerShell/Podman Setup..." -ForegroundColor Cyan

# 1. Test Project Initialization
Write-Host "1. Running initialization script..." -ForegroundColor Cyan
./powershell/Initialize-Project.ps1

# 2. Test Module Import
Write-Host "`n2. Importing WptManager module..." -ForegroundColor Cyan
Import-Module ./powershell/WptManager.psm1 -Force / -ErrorAction Stop

# 3. Test Container Control (Dry Run / Check)
Write-Host "`n3. Checking for podman-compose file..." -ForegroundColor Cyan
if (Test-Path ./powershell/podman-compose.yml) {
    Write-Host "podman-compose.yml found." -ForegroundColor Green
}
else {
    Write-Error "podman-compose.yml missing!"
}

# 4. Success message
Write-Host "`nVerification logic complete. To fully test, run 'Start-WptServer' (Note: This will download several GBs of images)." -ForegroundColor Green
