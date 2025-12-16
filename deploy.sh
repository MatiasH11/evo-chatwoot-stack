#!/bin/bash
set -e

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}  Production Deployment Script${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# Get the script directory
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

# Check if Docker is installed
if ! command -v docker &> /dev/null; then
    echo -e "${RED}ERROR: Docker is not installed!${NC}"
    echo "Please install Docker first: https://docs.docker.com/engine/install/"
    exit 1
fi

# Check if Docker Compose is installed
if ! docker compose version &> /dev/null; then
    echo -e "${RED}ERROR: Docker Compose is not installed!${NC}"
    echo "Please install Docker Compose first: https://docs.docker.com/compose/install/"
    exit 1
fi

# Get server's public IP
echo -e "${BLUE}[1/5] Detecting server IP...${NC}"
SERVER_IP=$(curl -s ifconfig.me || curl -s icanhazip.com || echo "UNKNOWN")
if [ "$SERVER_IP" = "UNKNOWN" ]; then
    echo -e "${YELLOW}  ⚠ Could not detect public IP automatically${NC}"
    read -p "  Please enter your server's public IP: " SERVER_IP
fi
echo -e "${GREEN}  ✓ Server IP: $SERVER_IP${NC}"
echo ""

# Start Infrastructure
echo -e "${BLUE}[2/5] Starting Infrastructure...${NC}"
cd "$SCRIPT_DIR/infrastructure"
docker compose up -d
echo "  Waiting for PostgreSQL to be ready..."
sleep 5
until docker exec shared_postgres pg_isready -U postgres_admin > /dev/null 2>&1; do
    echo "  Still waiting for PostgreSQL..."
    sleep 2
done
echo -e "${GREEN}  ✓ Infrastructure started${NC}"
echo ""

# Start Traefik
echo -e "${BLUE}[3/5] Starting Traefik...${NC}"
cd "$SCRIPT_DIR/traefik"
docker compose up -d
sleep 3
echo -e "${GREEN}  ✓ Traefik started${NC}"
echo ""

# Start Evolution API
echo -e "${BLUE}[4/5] Starting Evolution API...${NC}"
cd "$SCRIPT_DIR/evolution"
docker compose up -d
echo -e "${GREEN}  ✓ Evolution API started${NC}"
echo ""

# Start Chatwoot
echo -e "${BLUE}[5/5] Starting Chatwoot...${NC}"
cd "$SCRIPT_DIR/chatwoot"
docker compose up -d
echo "  Waiting for Chatwoot initialization..."
sleep 5
echo -e "${GREEN}  ✓ Chatwoot started${NC}"
echo ""

# Display access information
echo -e "${BLUE}========================================${NC}"
echo -e "${GREEN}✓ Deployment completed successfully!${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""
echo -e "${YELLOW}Access your services at:${NC}"
echo ""
echo -e "  ${GREEN}Evolution API:${NC}"
echo -e "    http://$SERVER_IP:8080"
echo -e "    http://$SERVER_IP:8080/manager"
echo ""
echo -e "  ${GREEN}Chatwoot:${NC}"
echo -e "    http://$SERVER_IP:3000"
echo ""
echo -e "  ${GREEN}Traefik Dashboard:${NC}"
echo -e "    http://$SERVER_IP:8081/dashboard/"
echo -e "    User: admin"
echo -e "    Pass: admin123 ${RED}(CHANGE THIS!)${NC}"
echo ""
echo -e "${YELLOW}Useful commands:${NC}"
echo "  docker ps                    # View all running containers"
echo "  docker compose logs -f       # View logs (run in each directory)"
echo "  ./enable-domain.sh           # Enable domain + SSL (when available)"
echo ""
echo -e "${YELLOW}Security reminder:${NC}"
echo -e "  ${RED}⚠${NC} Change Traefik dashboard password in traefik/.env"
echo -e "  ${RED}⚠${NC} Configure firewall to allow ports: 80, 443, 3000, 8080, 8081"
echo ""
