param(
    [string]$TargetUrl = "https://www.futurecityhyd.com"
)

$ErrorActionPreference = "Stop"

Write-Host "=========================================" -ForegroundColor Cyan
Write-Host "   WebPageTest automated test runner      " -ForegroundColor Cyan
Write-Host "=========================================" -ForegroundColor Cyan

# Resolve paths
$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Definition
$rootPath = Resolve-Path "$scriptPath/.." | Select-Object -ExpandProperty Path
Set-Location $rootPath

Write-Host "[1/3] Initializing Podman/WebPageTest environment..." -ForegroundColor Yellow
& "$scriptPath/Initialize-Project.ps1"

Write-Host "[2/3] Importing WebPageTest PowerShell module..." -ForegroundColor Yellow
Import-Module "$scriptPath/WptManager.psm1" -Force

Write-Host "[3/3] Ensuring WebPageTest containers are running..." -ForegroundColor Yellow
Start-WptServer

# Define the browser + connection profiles to rotate through.
# The local agent image currently supports Chrome; connectivity varies per run.
$profiles = @(
    @{ Name = "Chrome-5G";   Browser = "Chrome";  Connectivity = "5G"  },
    @{ Name = "Chrome-4G";   Browser = "Chrome";  Connectivity = "4G"  },
    @{ Name = "Chrome-3G";   Browser = "Chrome";  Connectivity = "3G"  },
    @{ Name = "Chrome-Cable";  Browser = "Chrome";  Connectivity = "Cable" }
)

# Keep state on disk so each run uses the next profile in sequence
$stateFile = Join-Path $scriptPath "AutoWptState.json"
$index = 0
if (Test-Path $stateFile) {
    try {
        $state = Get-Content $stateFile -Raw | ConvertFrom-Json
        if ($state -and $null -ne $state.Index) {
            $index = [int](($state.Index + 1) % $profiles.Count)
        }
    } catch {
        $index = 0
    }
}

$profile = $profiles[$index]
@{ Index = $index } | ConvertTo-Json | Set-Content $stateFile

Write-Host "\nUsing profile: $($profile.Name)" -ForegroundColor Cyan

# Build the WebPageTest API request
$params = @{
    url          = $TargetUrl
    location     = "Test"          # from docker/local/wptconfig/locations.ini
    k            = "123456789"     # matching the local key
    f            = "json"
    runs         = 9                # Number of Tests to Run = 9
    fvonly       = 0                # include both First View and Repeat View
    browser      = $profile.Browser
    connectivity = $profile.Connectivity
}

$query = ($params.GetEnumerator() | ForEach-Object {
    "$($_.Key)=$([uri]::EscapeDataString([string]$_.Value))"
}) -join "&"

# Use UriBuilder to guarantee a well-formed URL
$uriBuilder = [System.UriBuilder]::new("http", "localhost", 4000, "runtest.php")
$uriBuilder.Query = $query
$requestUri = $uriBuilder.Uri.AbsoluteUri

Write-Host "Submitting test for $TargetUrl ..." -ForegroundColor Cyan
Write-Host "Request: $requestUri" -ForegroundColor DarkGray

$logFile = Join-Path $scriptPath "AutoWebPageTest.log"
$status = "unknown"
$testId = $null
$statusText = ""

try {
    $response = Invoke-RestMethod -Uri $requestUri -Method Get
    if ($response.statusCode -eq 200 -and $response.data.testId) {
        $status = "success"
        $testId = $response.data.testId
        $statusText = "OK"
        Write-Host "Test submitted successfully. ID: $testId" -ForegroundColor Green
    }
    else {
        $status = "failed"
        $statusText = "HTTP $($response.statusCode): $($response.statusText)"
        Write-Warning "Failed to submit test. Status: $($response.statusCode) - $($response.statusText)"
    }
}
catch {
    $status = "error"
    $statusText = $_.Exception.Message
    Write-Warning "Error submitting test: $_"
}

$logEntry = [string]::Format(
    "{0:u},Profile={1},Browser={2},Connectivity={3},Status={4},TestId={5},Info={6}",
    (Get-Date),
    $profile.Name,
    $profile.Browser,
    $profile.Connectivity,
    $status,
    ($testId ? $testId : "-"),
    $statusText.Replace("`r"," ").Replace("`n"," ")
)

Add-Content -Path $logFile -Value $logEntry

Write-Host "Done." -ForegroundColor Green
