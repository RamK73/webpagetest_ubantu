#!/bin/bash

# Colors for output
CYAN='\033[0;36m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${CYAN}=========================================${NC}"
echo -e "${CYAN}   WebPageTest Podman Launcher           ${NC}"
echo -e "${CYAN}=========================================${NC}"

# Ensure we are in the correct directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"
cd "$ROOT_DIR"

# 1. Initialize environment (Podman, etc.)
echo -e "\n${YELLOW}[1/3] Initializing environment...${NC}"
bash ./ubuntu/initialize-project.sh

# 2. Source management functions
echo -e "\n${YELLOW}[2/3] Loading WebPageTest functions...${NC}"
source ./ubuntu/wpt-manager.sh

# 3. Start the containers
echo -e "\n${YELLOW}[3/3] Starting WebPageTest containers...${NC}"
start_wpt_server

echo -e "\n${GREEN}=========================================${NC}"
echo -e "${GREEN}   WebPageTest is now starting!          ${NC}"
echo -e "${GREEN}=========================================${NC}"
echo -e "UI: http://localhost:4000"
echo -e "Install Check: http://localhost:4000/install/"
echo -e "\nYou can now use the following commands in this session:"
echo -e " - get_wpt_status        : Check container and agent status"
echo -e " - submit_wpt_test <url> : Submit a new test"
echo -e " - get_wpt_result <test_id>: Get test results"
echo -e " - stop_wpt_server       : Stop all containers"
echo -e "${GREEN}=========================================${NC}"