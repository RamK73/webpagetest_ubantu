Write-Host "=========================================" -ForegroundColor Cyan
Write-Host "   WebPageTest Podman Launcher           " -ForegroundColor Cyan
Write-Host "=========================================" -ForegroundColor Cyan

# Ensure we are in the correct directory
$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Definition
$rootPath = Split-Path -Parent $scriptPath
Set-Location $rootPath

# 1. Initialize environment (Podman, machine, etc.)
Write-Host "`n[1/3] Initializing environment..." -ForegroundColor Yellow
./powershell/Initialize-Project.ps1

# 2. Import management module
Write-Host "`n[2/3] Importing WebPageTest module..." -ForegroundColor Yellow
Import-Module ./powershell/WptManager.psm1 -Force

# 3. Start the containers
Write-Host "`n[3/3] Starting WebPageTest containers..." -ForegroundColor Yellow
Start-WptServer

Write-Host "`n=========================================" -ForegroundColor Green
Write-Host "   WebPageTest is now starting!          " -ForegroundColor Green
Write-Host "=========================================" -ForegroundColor Green
Write-Host "UI: http://localhost"
Write-Host "Install Check: http://localhost/install/"
Write-Host "`nYou can now use the following commands in this session:"
Write-Host " - Get-WptStatus        : Check container and agent status"
Write-Host " - Submit-WptTest -Url X : Submit a new test"
Write-Host " - Get-WptResult -TestId Y: Get test results"
Write-Host " - Stop-WptServer       : Stop all containers"
Write-Host "=========================================" -ForegroundColor Green
