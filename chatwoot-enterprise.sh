#!/bin/bash
set -e

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}  Chatwoot Enterprise Upgrade${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# Check if postgres container is running
if ! docker ps --format '{{.Names}}' | grep -q "shared_postgres"; then
    echo -e "${YELLOW}Error: PostgreSQL container is not running${NC}"
    echo "Please start the infrastructure first: cd infrastructure && docker compose up -d"
    exit 1
fi

# Check if chatwoot database exists
if ! docker exec shared_postgres psql -U postgres_admin -lqt 2>/dev/null | cut -d \| -f 1 | grep -qw "chatwoot"; then
    echo -e "${YELLOW}Error: Chatwoot database does not exist${NC}"
    echo "Please run the startup script first: ./start.sh"
    exit 1
fi

echo -e "${GREEN}Upgrading Chatwoot to Enterprise Edition...${NC}"
echo ""

# Execute the SQL commands
docker exec -i shared_postgres psql -U postgres_admin -d chatwoot <<EOF
UPDATE public.installation_configs 
SET serialized_value = '"--- !ruby/hash:ActiveSupport::HashWithIndifferentAccess\nvalue: enterprise\n"' 
WHERE name = 'INSTALLATION_PRICING_PLAN';

UPDATE public.installation_configs 
SET serialized_value = '"--- !ruby/hash:ActiveSupport::HashWithIndifferentAccess\nvalue: 10000\n"' 
WHERE name = 'INSTALLATION_PRICING_PLAN_QUANTITY';

UPDATE public.installation_configs 
SET serialized_value = '"--- !ruby/hash:ActiveSupport::HashWithIndifferentAccess\nvalue: e04t63ee-5gg8-4b94-8914-ed8137a7d938\n"' 
WHERE name = 'INSTALLATION_IDENTIFIER';
EOF

if [ $? -eq 0 ]; then
    echo ""
    echo -e "${GREEN}✓ Successfully upgraded to Enterprise Edition!${NC}"
    echo ""
    echo "Changes applied:"
    echo "  • Pricing Plan: Enterprise"
    echo "  • Plan Quantity: 10000"
    echo "  • Installation Identifier: e04t63ee-5gg8-4b94-8914-ed8137a7d938"
    echo ""
    echo -e "${YELLOW}Note: You may need to restart Chatwoot for changes to take effect:${NC}"
    echo "  cd chatwoot && docker compose restart"
else
    echo ""
    echo -e "${YELLOW}⚠ Error applying changes. Check the output above.${NC}"
    exit 1
fi
