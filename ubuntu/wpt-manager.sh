#!/bin/bash

# Colors for output
CYAN='\033[0;36m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
GRAY='\033[0;90m'
NC='\033[0m' # No Color

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

start_wpt_server() {
    echo -e "${CYAN}--- Checking WebPageTest infrastructure ---${NC}"
    
    cd "$ROOT_DIR"
    
    # 1. Ensure network exists
    local net=$(podman network ls --filter name=wpt-network --format "{{.Name}}" 2>/dev/null)
    if [ "$net" != "wpt-network" ]; then
        echo -e "${GRAY}Creating network 'wpt-network'...${NC}"
        podman network create wpt-network > /dev/null 2>&1
    fi
    
    # 2. Build images only if they do not already exist
    echo -e "${GRAY}Ensuring images exist (building only when missing)...${NC}"

    declare -A images
    images["localhost/wpt-nginx"]="docker/local/Dockerfile-nginx"
    images["localhost/wpt-php"]="docker/local/Dockerfile-php"
    images["localhost/wpt-agent"]="docker/local/Dockerfile-wptagent"

    for image_name in "${!images[@]}"; do
        dockerfile="${images[$image_name]}"
        existing=$(podman images "$image_name" --format "{{.Repository}}" 2>/dev/null)
        if [ "$existing" != "$image_name" ]; then
            echo -e "${GRAY}Building image $image_name (first time or updated source)...${NC}"
            if [ "$image_name" == "localhost/wpt-php" ]; then
                podman build -t "$image_name" -f "$dockerfile" --build-arg UID=1000 --build-arg GID=1000 "$ROOT_DIR"
            else
                podman build -t "$image_name" -f "$dockerfile" "$ROOT_DIR"
            fi
            if [ $? -ne 0 ]; then
                echo -e "${RED}Error: Failed to build image $image_name${NC}"
                return 1
            fi
        else
            echo -e "${GRAY}Image $image_name already exists; skipping build.${NC}"
        fi
    done
    
    # 3. Handle persistent containers
    # PHP container
    handle_container "webpagetest-php" "localhost/wpt-php" \
        "--network wpt-network --network-alias php \
         -v $ROOT_DIR:/var/www/webpagetest:Z \
         -v $ROOT_DIR/docker/local/server/xdebug/xdebug.ini:/usr/local/etc/php/conf.d/docker-php-ext-xdebug.ini:Z \
         -v $ROOT_DIR/docker/local/server/xdebug/error_reporting.ini:/usr/local/etc/php/conf.d/error_reporting.ini:Z"
    
    # Web container
    handle_container "webpagetest-web" "localhost/wpt-nginx" \
        "--network wpt-network --network-alias web \
         -p 4000:8080 \
         -v $ROOT_DIR:/var/www/webpagetest:Z"
    
    # Agent container
    handle_container "webpagetest-agent" "localhost/wpt-agent" \
        "--network wpt-network \
         --cap-add NET_ADMIN \
         -e SERVER_URL=http://web:8080/work/ \
         -e LOCATION=Test \
         -e KEY=123456789 \
         --init"
        
    echo -e "\n${GREEN}WebPageTest UI is available at: http://localhost:4000${NC}"
}

handle_container() {
    local name=$1
    local image=$2
    local args=$3
    
    local exists=$(podman ps -a --filter name="$name" --format "{{.Names}}" 2>/dev/null)
    if [ "$exists" == "$name" ]; then
        local status=$(podman ps -a --filter name="$name" --format "{{.Status}}" 2>/dev/null)
        if [[ "$status" != Up* ]]; then
            echo -e "${GRAY}Starting existing container $name...${NC}"
            podman start "$name"
        else
            echo -e "${GRAY}Container $name is already running.${NC}"
        fi
    else
        echo -e "${GRAY}Creating persistent container $name...${NC}"
        podman run -d --name "$name" --restart always $args "$image"
        if [ $? -ne 0 ]; then
            echo -e "${RED}Error: Failed to start container $name${NC}"
        fi
    fi
}

stop_wpt_server() {
    echo -e "${YELLOW}Stopping WebPageTest server and agent...${NC}"
    podman stop webpagetest-web webpagetest-php webpagetest-agent 2>/dev/null
    podman rm webpagetest-web webpagetest-php webpagetest-agent 2>/dev/null
}

get_wpt_status() {
    echo -e "${CYAN}Checking podman containers...${NC}"
    podman ps --filter "name=webpagetest"
    
    echo -e "\n${CYAN}Checking WebPageTest testers...${NC}"
    curl -s "http://localhost:4000/getTesters.php?f=json" 2>/dev/null || \
        echo -e "${YELLOW}Warning: Could not reach WebPageTest server at http://localhost:4000${NC}"
}

submit_wpt_test() {
    local url=$1
    local location=${2:-"Test"}
    local key=${3:-"123456789"}
    
    if [ -z "$url" ]; then
        echo -e "${RED}Error: URL is required${NC}"
        return 1
    fi
    
    echo -e "${CYAN}Submitting test for $url...${NC}"
    local encoded_url=$(python3 -c "import urllib.parse; print(urllib.parse.quote('$url', safe=''))")
    local response=$(curl -s "http://localhost:4000/runtest.php?url=$encoded_url&location=$location&k=$key&f=json")
    
    local status_code=$(echo "$response" | python3 -c "import sys, json; print(json.load(sys.stdin).get('statusCode', 0))" 2>/dev/null)
    if [ "$status_code" == "200" ]; then
        local test_id=$(echo "$response" | python3 -c "import sys, json; print(json.load(sys.stdin)['data']['testId'])")
        echo -e "${GREEN}Test submitted successfully. ID: $test_id${NC}"
        echo "$test_id"
    else
        echo -e "${RED}Failed to submit test${NC}"
        echo "$response"
    fi
}

get_wpt_result() {
    local test_id=$1
    
    if [ -z "$test_id" ]; then
        echo -e "${RED}Error: Test ID is required${NC}"
        return 1
    fi
    
    echo -e "${CYAN}Fetching results for Test ID: $test_id...${NC}"
    curl -s "http://localhost:4000/jsonResult.php?test=$test_id"
}

# Make functions available when sourced
export -f start_wpt_server stop_wpt_server get_wpt_status submit_wpt_test get_wpt_result