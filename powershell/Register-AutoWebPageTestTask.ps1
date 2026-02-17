param(
    [string]$TaskName = "WebPageTest Auto Runner",
    [TimeSpan]$Interval = [TimeSpan]::FromMinutes(30)
)

Write-Host "Registering scheduled task '$TaskName' to run every $($Interval.TotalMinutes) minutes..." -ForegroundColor Cyan

$scriptPath = Join-Path $PSScriptRoot "Auto-WebPageTest.ps1"
if (-not (Test-Path $scriptPath)) {
    Write-Error "Auto-WebPageTest.ps1 not found at $scriptPath"
    exit 1
}

$escapedScript = $scriptPath.Replace('"', '""')
$arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$escapedScript`""

$action = New-ScheduledTaskAction -Execute "powershell.exe" -Argument $arguments

$startTime = (Get-Date).AddMinutes(1)
$trigger = New-ScheduledTaskTrigger -Once -At $startTime -RepetitionInterval $Interval -RepetitionDuration ([TimeSpan]::FromDays(3650))

$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable

try {
    Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $trigger -Settings $settings -Description "Runs WebPageTest Auto-WebPageTest.ps1 every $($Interval.TotalMinutes) minutes." -User $env:UserName -Force | Out-Null
    Write-Host "Scheduled task '$TaskName' registered successfully." -ForegroundColor Green
    Write-Host "It will first run at $startTime and then every $($Interval.TotalMinutes) minutes." -ForegroundColor Green
}
catch {
    Write-Error "Failed to register scheduled task: $_"
    exit 1
}
