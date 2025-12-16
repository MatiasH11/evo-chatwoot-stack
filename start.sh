#!/bin/bash
set -e

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}  Multi-Service Startup Script${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# Get the script directory (works on Linux and Windows)
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

# Function to check if a container is running
is_container_running() {
    docker ps --format '{{.Names}}' | grep -q "^$1$"
}

# Function to check if a database exists
db_exists() {
    local db_name=$1
    docker exec shared_postgres psql -U postgres_admin -lqt 2>/dev/null | cut -d \| -f 1 | grep -qw "$db_name"
}

# Function to check if database has tables
db_has_tables() {
    local db_name=$1
    local table_count=$(docker exec shared_postgres psql -U postgres_admin -d "$db_name" -t -c "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = 'public';" 2>/dev/null | tr -d ' ')
    [ "$table_count" -gt 0 ]
}

echo -e "${GREEN}[1/4] Starting Infrastructure...${NC}"
cd "$SCRIPT_DIR/infrastructure"

if is_container_running "shared_postgres" && is_container_running "shared_redis"; then
    echo -e "${YELLOW}  ✓ Infrastructure already running${NC}"
else
    echo "  Starting PostgreSQL and Redis..."
    docker compose up -d
    echo "  Waiting for services to be healthy..."
    sleep 5
    
    # Wait for PostgreSQL to be ready
    until docker exec shared_postgres pg_isready -U postgres_admin > /dev/null 2>&1; do
        echo "  Waiting for PostgreSQL..."
        sleep 2
    done
    echo -e "${GREEN}  ✓ Infrastructure started${NC}"
fi

# Check and create databases if they don't exist
echo ""
echo -e "${GREEN}[2/4] Checking Databases...${NC}"

if ! db_exists "evolution"; then
    echo "  Creating evolution database..."
    docker exec shared_postgres psql -U postgres_admin -c "CREATE DATABASE evolution;"
    echo -e "${GREEN}  ✓ Evolution database created${NC}"
else
    if db_has_tables "evolution"; then
        echo -e "${YELLOW}  ✓ Evolution database exists with data (skipping)${NC}"
    else
        echo -e "${YELLOW}  ✓ Evolution database exists (empty)${NC}"
    fi
fi

if ! db_exists "chatwoot"; then
    echo "  Creating chatwoot database..."
    docker exec shared_postgres psql -U postgres_admin -c "CREATE DATABASE chatwoot;"
    echo -e "${GREEN}  ✓ Chatwoot database created${NC}"
else
    if db_has_tables "chatwoot"; then
        echo -e "${YELLOW}  ✓ Chatwoot database exists with data (skipping)${NC}"
    else
        echo -e "${YELLOW}  ✓ Chatwoot database exists (empty)${NC}"
    fi
fi

echo ""
echo -e "${GREEN}[3/4] Starting Evolution API...${NC}"
cd "$SCRIPT_DIR/evolution"

if is_container_running "evolution_api"; then
    echo -e "${YELLOW}  ✓ Evolution API already running${NC}"
else
    echo "  Starting Evolution API..."
    docker compose up -d
    echo -e "${GREEN}  ✓ Evolution API started${NC}"
fi

echo ""
echo -e "${GREEN}[4/4] Starting Chatwoot...${NC}"
cd "$SCRIPT_DIR/chatwoot"

# Check if Chatwoot needs initialization
NEEDS_INIT=false
if ! db_has_tables "chatwoot"; then
    NEEDS_INIT=true
    echo -e "${YELLOW}  Chatwoot database is empty - initialization required${NC}"
fi

if is_container_running "chatwoot_app"; then
    echo -e "${YELLOW}  ✓ Chatwoot already running${NC}"
else
    echo "  Starting Chatwoot..."
    docker compose up -d
    
    if [ "$NEEDS_INIT" = true ]; then
        echo "  Waiting for initialization to complete..."
        echo "  (This may take a few minutes on first run)"
        
        # Wait for init container to complete
        timeout=300  # 5 minutes timeout
        elapsed=0
        while [ $elapsed -lt $timeout ]; do
            if ! docker ps -a --format '{{.Names}}' | grep -q "chatwoot_init"; then
                break
            fi
            
            init_status=$(docker inspect chatwoot_init --format='{{.State.Status}}' 2>/dev/null || echo "not_found")
            if [ "$init_status" = "exited" ]; then
                exit_code=$(docker inspect chatwoot_init --format='{{.State.ExitCode}}' 2>/dev/null)
                if [ "$exit_code" = "0" ]; then
                    echo -e "${GREEN}  ✓ Database initialization completed successfully${NC}"
                    break
                else
                    echo -e "${YELLOW}  ⚠ Init container exited with code $exit_code${NC}"
                    echo "  Check logs: docker logs chatwoot_init"
                    break
                fi
            fi
            
            sleep 5
            elapsed=$((elapsed + 5))
        done
        
        if [ $elapsed -ge $timeout ]; then
            echo -e "${YELLOW}  ⚠ Initialization timeout - check logs: docker logs chatwoot_init${NC}"
        fi
    fi
    
    echo -e "${GREEN}  ✓ Chatwoot started${NC}"
fi

echo ""
echo -e "${BLUE}========================================${NC}"
echo -e "${GREEN}✓ All services started successfully!${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""
echo "Services available at:"
echo "  • Evolution API:  http://localhost:8080"
echo "  • Evolution Manager: http://localhost:8080/manager"
echo "  • Chatwoot:       http://localhost:3000"
echo ""
echo "To check status: docker ps"
echo "To view logs:"
echo "  • Infrastructure: cd infrastructure && docker compose logs -f"
echo "  • Evolution:      cd evolution && docker compose logs -f"
echo "  • Chatwoot:       cd chatwoot && docker compose logs -f"
echo ""
