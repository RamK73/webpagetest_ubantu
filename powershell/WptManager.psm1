function Start-WptServer {
    [CmdletBinding()]
    param()
    process {
        Write-Host "--- Checking WebPageTest infrastructure ---" -ForegroundColor Cyan
        
        $rootPath = Resolve-Path "$PSScriptRoot/.." | Select-Object -ExpandProperty Path
        
        # 1. Ensure network exists
        $net = & podman network ls --filter name=wpt-network --format "{{.Name}}"
        if ($net -ne "wpt-network") {
            Write-Host "Creating network 'wpt-network'..." -ForegroundColor Gray
            & podman network create wpt-network | Out-Null
        }
        
        # 2. Build images (if needed)
        Write-Host "Ensuring images exist (building if missing)..." -ForegroundColor Gray
        & podman build -t localhost/wpt-nginx -f "$rootPath/docker/local/Dockerfile-nginx" "$rootPath"
        & podman build -t localhost/wpt-php --build-arg UID=1000 --build-arg GID=1000 -f "$rootPath/docker/local/Dockerfile-php" "$rootPath"
        & podman build -t localhost/wpt-agent -f "$rootPath/docker/local/Dockerfile-wptagent" "$rootPath"
        
        # 3. Handle persistent containers
        $containers = @(
            @{ 
                Name  = "webpagetest-php"
                Image = "localhost/wpt-php"
                Args  = @(
                    "--network", "wpt-network", "--network-alias", "php",
                    "-v", "$($rootPath):/var/www/webpagetest:Z",
                    "-v", "$($rootPath)/docker/local/server/xdebug/xdebug.ini:/usr/local/etc/php/conf.d/docker-php-ext-xdebug.ini:Z",
                    "-v", "$($rootPath)/docker/local/server/xdebug/error_reporting.ini:/usr/local/etc/php/conf.d/error_reporting.ini:Z",
                    "-v", "$($rootPath)/docker/local/wptconfig/settings.ini:/var/www/webpagetest/www/settings/settings.ini:Z",
                    "-v", "$($rootPath)/docker/local/wptconfig/keys.ini:/var/www/webpagetest/www/settings/keys.ini:Z",
                    "-v", "$($rootPath)/docker/local/wptconfig/locations.ini:/var/www/webpagetest/www/settings/locations.ini:Z"
                )
            },
            @{
                Name  = "webpagetest-web"
                Image = "localhost/wpt-nginx"
                Args  = @(
                    "--network", "wpt-network", "--network-alias", "web",
                    "-p", "4000:8080",
                    "-v", "$($rootPath):/var/www/webpagetest:Z",
                    "-v", "$($rootPath)/docker/local/wptconfig/settings.ini:/var/www/webpagetest/www/settings/settings.ini:Z",
                    "-v", "$($rootPath)/docker/local/wptconfig/keys.ini:/var/www/webpagetest/www/settings/keys.ini:Z",
                    "-v", "$($rootPath)/docker/local/wptconfig/locations.ini:/var/www/webpagetest/www/settings/locations.ini:Z",
                    "-v", "$($rootPath)/docker/local/server/config/connectivity.ini:/var/www/webpagetest/www/settings/connectivity.ini:Z",
                    "-v", "$($rootPath)/docker/local/server/config/mobile_devices.ini:/var/www/webpagetest/www/settings/mobile_devices.ini:Z"
                )
            },
            @{
                Name  = "webpagetest-agent"
                Image = "localhost/wpt-agent"
                Args  = @(
                    "--network", "wpt-network",
                    "--cap-add", "NET_ADMIN",
                    "-e", "SERVER_URL=http://web:8080/work/",
                    "-e", "LOCATION=Test",
                    "-e", "KEY=123456789",
                    "--init"
                )
            }
        )

        foreach ($c in $containers) {
            $name = $c.Name
            $exists = & podman ps -a --filter name=$name --format "{{.Names}}"
            if ($exists -eq $name) {
                $status = & podman ps -a --filter name=$name --format "{{.Status}}"
                if ($status -notlike "Up*") {
                    Write-Host "Starting existing container $name..." -ForegroundColor Gray
                    & podman start $name
                }
                else {
                    Write-Host "Container $name is already running." -ForegroundColor Gray
                }
            }
            else {
                Write-Host "Creating persistent container $name..." -ForegroundColor Gray
                & podman run -d --name $name --restart always @($c.Args) $c.Image
                if ($LASTEXITCODE -ne 0) {
                    Write-Error "Failed to start container $name"
                }
            }
        }
            
        Write-Host "`nWebPageTest UI is available at: http://localhost:4000" -ForegroundColor Green
    }
}

function Stop-WptServer {
    [CmdletBinding()]
    param()
    process {
        Write-Host "Stopping WebPageTest server and agent..." -ForegroundColor Yellow
        & podman stop webpagetest-web webpagetest-php webpagetest-agent 2>$null
        & podman rm webpagetest-web webpagetest-php webpagetest-agent 2>$null
    }
}

function Get-WptStatus {
    [CmdletBinding()]
    param()
    process {
        Write-Host "Checking podman containers..." -ForegroundColor Cyan
        podman ps --filter "name=webpagetest"
        
        Write-Host "`nChecking WebPageTest testers..." -ForegroundColor Cyan
        try {
            Invoke-RestMethod -Uri "http://localhost:4000/getTesters.php?f=json" -ErrorAction Stop
        }
        catch {
            Write-Warning "Could not reach WebPageTest server at http://localhost:4000"
        }
    }
}

function Submit-WptTest {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Url,
        [string]$Location = "Test",
        [string]$Key = "123456789"
    )
    process {
        Write-Host "Submitting test for $Url..." -ForegroundColor Cyan
        $uri = "http://localhost:4000/runtest.php?url=$([Uri]::EscapeDataString($Url))&location=$Location&k=$Key&f=json"
        try {
            $response = Invoke-RestMethod -Uri $uri -Method Get
            if ($response.statusCode -eq 200) {
                Write-Host "Test submitted successfully. ID: $($response.data.testId)" -ForegroundColor Green
                return $response.data.testId
            }
            else {
                Write-Error "Failed to submit test: $($response.statusText)"
            }
        }
        catch {
            Write-Error "Error submitting test: $_"
        }
    }
}

function Get-WptResult {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$TestId
    )
    process {
        Write-Host "Fetching results for Test ID: $TestId..." -ForegroundColor Cyan
        $uri = "http://localhost:4000/jsonResult.php?test=$TestId"
        try {
            return Invoke-RestMethod -Uri $uri -Method Get
        }
        catch {
            Write-Error "Error fetching test results: $_"
        }
    }
}

Export-ModuleMember -Function Start-WptServer, Stop-WptServer, Get-WptStatus, Submit-WptTest, Get-WptResult
