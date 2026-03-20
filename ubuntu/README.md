# WebPageTest for Ubuntu

This directory contains Ubuntu/Linux-compatible scripts for running WebPageTest with Podman.

## Prerequisites

1. **Podman**: Install Podman on Ubuntu
   ```bash
   sudo apt update
   sudo apt install -y podman
   ```

2. **Python 3**: Required for URL encoding (usually pre-installed on Ubuntu)
   ```bash
   sudo apt install -y python3
   ```

3. **curl**: Required for API calls (usually pre-installed on Ubuntu)
   ```bash
   sudo apt install -y curl
   ```

## Quick Start

1. Navigate to the project root directory:
   ```bash
   cd /path/to/WebPageTest-Podman
   ```

2. Run the launcher script:
   ```bash
   ./ubuntu/run-webpagetest.sh
   ```

3. Once the setup is complete, access the UI at: **http://localhost:4000**

## Available Commands

After running the launcher, you can use these commands in your terminal:

- **Start the server**: `start_wpt_server`
- **Stop the server**: `stop_wpt_server`
- **Check status**: `get_wpt_status`
- **Submit a test**: `submit_wpt_test "https://example.com"`
- **Get test results**: `get_wpt_result <test_id>`

## Manual Usage

If you prefer to run commands manually without the launcher:

1. Source the management script:
   ```bash
   source ./ubuntu/wpt-manager.sh
   ```

2. Use any of the available functions:
   ```bash
   start_wpt_server
   stop_wpt_server
   get_wpt_status
   submit_wpt_test "https://example.com"
   get_wpt_result "test_id_here"
   ```

## Configuration

The local configuration files are located in `docker/local/wptconfig/`:

- `locations.ini`: Defines test locations and browsers
- `settings.ini`: Main server settings
- `connectivity.ini`: Network speed profiles

These files are mapped directly into the containers for persistent settings.

## Troubleshooting

### Podman not running
If you get an error about Podman not running:
```bash
# Check Podman status
podman info

# If needed, start Podman service (systemd)
systemctl --user start podman
```

### Port 4000 already in use
If port 4000 is already in use, you can modify the port in `ubuntu/wpt-manager.sh`:
```bash
# Change this line in the handle_container call for "webpagetest-web"
-p 4000:8080  # Change 4000 to another port like 4001
```

### Container issues
To clean up and start fresh:
```bash
# Stop and remove all containers
podman stop webpagetest-web webpagetest-php webpagetest-agent
podman rm webpagetest-web webpagetest-php webpagetest-agent

# Remove images if needed
podman rmi localhost/wpt-nginx localhost/wpt-php localhost/wpt-agent

# Start fresh
./ubuntu/run-webpagetest.sh
```

## Differences from Windows Setup

- Uses native Podman instead of Podman Machine (no VM needed on Linux)
- Uses bash scripts instead of PowerShell
- No Windows-specific path handling
- Direct access to Podman socket (no machine abstraction)

## System Requirements

- Ubuntu 20.04 or later (or compatible Linux distribution)
- Podman 3.0 or later
- At least 4GB RAM recommended
- At least 10GB free disk space for images and containers