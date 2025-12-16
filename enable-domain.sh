#!/bin/bash
set -e

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}  Enable Domain + SSL Configuration${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# Get the script directory
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

# Prompt for domain
echo -e "${YELLOW}This script will configure your services to use a custom domain with SSL.${NC}"
echo ""
read -p "Enter your domain (e.g., example.com): " DOMAIN
read -p "Enter your email for Let's Encrypt: " EMAIL

if [ -z "$DOMAIN" ] || [ -z "$EMAIL" ]; then
    echo -e "${RED}ERROR: Domain and email are required!${NC}"
    exit 1
fi

echo ""
echo -e "${YELLOW}Please configure your DNS records:${NC}"
echo "  evo.$DOMAIN       → A record → $(curl -s ifconfig.me)"
echo "  chatwoot.$DOMAIN  → A record → $(curl -s ifconfig.me)"
echo ""
read -p "Have you configured DNS? (yes/no): " DNS_READY

if [ "$DNS_READY" != "yes" ]; then
    echo -e "${YELLOW}Please configure DNS first, then run this script again.${NC}"
    exit 0
fi

# Update Traefik configuration
echo ""
echo -e "${BLUE}[1/3] Updating Traefik configuration...${NC}"
cd "$SCRIPT_DIR/traefik"

# Update .env file
sed -i "s/USE_DOMAIN=false/USE_DOMAIN=true/" .env
sed -i "s/DOMAIN=.*/DOMAIN=$DOMAIN/" .env
sed -i "s/LETSENCRYPT_EMAIL=.*/LETSENCRYPT_EMAIL=$EMAIL/" .env

# Update docker-compose to enable Let's Encrypt
cat > docker-compose.yaml << 'EOF'
services:
  traefik:
    image: traefik:v3.0
    container_name: traefik
    restart: always
    command:
      # API and Dashboard
      - --api.dashboard=true
      - --api.insecure=true
      
      # Docker provider
      - --providers.docker=true
      - --providers.docker.exposedbydefault=false
      - --providers.docker.network=shared_network
      
      # Entry points
      - --entrypoints.web.address=:80
      - --entrypoints.websecure.address=:443
      - --entrypoints.traefik.address=:8081
      
      # Let's Encrypt
      - --certificatesresolvers.letsencrypt.acme.email=${LETSENCRYPT_EMAIL}
      - --certificatesresolvers.letsencrypt.acme.storage=/letsencrypt/acme.json
      - --certificatesresolvers.letsencrypt.acme.httpchallenge.entrypoint=web
      
      # HTTP to HTTPS redirect
      - --entrypoints.web.http.redirections.entrypoint.to=websecure
      - --entrypoints.web.http.redirections.entrypoint.scheme=https
      
      # Logging
      - --log.level=INFO
      - --accesslog=true
    ports:
      - "80:80"
      - "443:443"
      - "8081:8081"
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock:ro
      - traefik_letsencrypt:/letsencrypt
    networks:
      - shared_network
    labels:
      - "traefik.enable=true"
      # Dashboard
      - "traefik.http.routers.dashboard.rule=PathPrefix(`/api`) || PathPrefix(`/dashboard`)"
      - "traefik.http.routers.dashboard.entrypoints=traefik"
      - "traefik.http.routers.dashboard.service=api@internal"
      - "traefik.http.routers.dashboard.middlewares=dashboard-auth"
      - "traefik.http.middlewares.dashboard-auth.basicauth.users=${TRAEFIK_DASHBOARD_PASSWORD_HASH}"

volumes:
  traefik_letsencrypt:

networks:
  shared_network:
    external: true
EOF

docker compose up -d
echo -e "${GREEN}  ✓ Traefik updated${NC}"

# Update Evolution labels
echo ""
echo -e "${BLUE}[2/3] Updating Evolution API...${NC}"
cd "$SCRIPT_DIR/evolution"

# Update docker-compose with domain-based routing
sed -i 's|traefik.http.routers.evolution.rule=PathPrefix(`/`)|traefik.http.routers.evolution.rule=Host(`evo.'"$DOMAIN"'`)|' docker-compose.yaml
sed -i 's|traefik.http.routers.evolution.entrypoints=web|traefik.http.routers.evolution.entrypoints=websecure|' docker-compose.yaml
sed -i '/traefik.http.services.evolution.loadbalancer.server.port=8080/a\      - "traefik.http.routers.evolution.tls.certresolver=letsencrypt"' docker-compose.yaml

docker compose up -d
echo -e "${GREEN}  ✓ Evolution API updated${NC}"

# Update Chatwoot labels
echo ""
echo -e "${BLUE}[3/3] Updating Chatwoot...${NC}"
cd "$SCRIPT_DIR/chatwoot"

# Update docker-compose with domain-based routing
sed -i 's|traefik.http.routers.chatwoot.rule=PathPrefix(`/`)|traefik.http.routers.chatwoot.rule=Host(`chatwoot.'"$DOMAIN"'`)|' docker-compose.yaml
sed -i 's|traefik.http.routers.chatwoot.entrypoints=web|traefik.http.routers.chatwoot.entrypoints=websecure|' docker-compose.yaml
sed -i '/traefik.http.services.chatwoot.loadbalancer.server.port=3000/a\      - "traefik.http.routers.chatwoot.tls.certresolver=letsencrypt"' docker-compose.yaml

docker compose up -d
echo -e "${GREEN}  ✓ Chatwoot updated${NC}"

# Display new access information
echo ""
echo -e "${BLUE}========================================${NC}"
echo -e "${GREEN}✓ Domain configuration completed!${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""
echo -e "${YELLOW}Your services are now available at:${NC}"
echo ""
echo -e "  ${GREEN}Evolution API:${NC}"
echo -e "    https://evo.$DOMAIN"
echo -e "    https://evo.$DOMAIN/manager"
echo ""
echo -e "  ${GREEN}Chatwoot:${NC}"
echo -e "    https://chatwoot.$DOMAIN"
echo ""
echo -e "${YELLOW}Note:${NC} SSL certificates may take a few minutes to be issued."
echo "You can check the status with: docker logs traefik"
echo ""
