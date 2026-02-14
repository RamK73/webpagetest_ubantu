Write-Host "Initializing WebPageTest Podman Project..." -ForegroundColor Green

# 1. Check for Podman
if (!(Get-Command podman -ErrorAction SilentlyContinue)) {
    Write-Error "Podman not found. Please install Podman for Desktop or CLI."
    exit 1
}

# 2. Check for podman-compose
if (!(Get-Command podman-compose -ErrorAction SilentlyContinue)) {
    Write-Warning "podman-compose not found. Attempting to install via pip..."
    pip install podman-compose
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Failed to install podman-compose. Please install it manually: pip install podman-compose"
        exit 1
    }
}

# 3. Check for Podman Machine (Windows specific)
$machineStatus = podman machine list --format "{{.LastUp}}"
if ([string]::IsNullOrWhiteSpace($machineStatus)) {
    Write-Host "No podman machine found. Creating default machine..." -ForegroundColor Cyan
    podman machine init
}

$machineRunning = podman machine list --format "{{.Running}}"
if ($machineRunning -ne "true") {
    Write-Host "Starting podman machine..." -ForegroundColor Cyan
    podman machine start
}

# 4. Verify local configuration
$configDir = Join-Path (Get-Location) "docker/local/wptconfig"
if (!(Test-Path $configDir)) {
    Write-Error "Expected configuration directory not found at $configDir"
    exit 1
}

Write-Host "Initialization complete. You can now start the server using:" -ForegroundColor Green
Write-Host "Import-Module ./powershell/WptManager.psm1"
Write-Host "Start-WptServer"
