#!/bin/bash

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
CYAN='\033[0;36m'
GRAY='\033[0;90m'
NC='\033[0m' # No Color

echo -e "${GREEN}Initializing WebPageTest Podman Project...${NC}"

# 1. Check for Podman
if ! command -v podman &> /dev/null; then
    echo -e "${RED}Error: Podman not found. Please install Podman.${NC}"
    echo -e "Install with: sudo apt update && sudo apt install -y podman"
    exit 1
fi

# 2. Check for podman-compose (optional)
if ! command -v podman-compose &> /dev/null; then
    echo -e "${YELLOW}Warning: podman-compose not found. It is optional for this setup; continuing without it.${NC}"
fi

# 3. Check Podman status
echo -e "${GRAY}Checking Podman status...${NC}"
podman info > /dev/null 2>&1
if [ $? -ne 0 ]; then
    echo -e "${YELLOW}Warning: Podman check failed. This might be a storage configuration issue.${NC}"
    echo -e "${YELLOW}Attempting to reset Podman storage...${NC}"
    
    # Try to reset storage if there's a configuration mismatch
    podman system migrate 2>/dev/null || true
    
    # Check again
    podman info > /dev/null 2>&1
    if [ $? -ne 0 ]; then
        echo -e "${RED}Error: Podman is not running properly.${NC}"
        echo -e "${YELLOW}If you see a 'database configuration mismatch' error, try:${NC}"
        echo -e "  1. Close VS Code and run from a regular terminal"
        echo -e "  2. Or reset Podman storage: podman system reset"
        echo -e "  3. Or use: rm -rf ~/.local/share/containers/storage"
        exit 1
    fi
fi

# 4. Verify local configuration
CONFIG_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/docker/local/wptconfig"
if [ ! -d "$CONFIG_DIR" ]; then
    echo -e "${RED}Error: Expected configuration directory not found at $CONFIG_DIR${NC}"
    exit 1
fi

echo -e "${GREEN}Initialization complete. You can now start the server using:${NC}"
echo -e "source ./ubuntu/wpt-manager.sh"
echo -e "start_wpt_server"