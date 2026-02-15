#!/bin/bash

#
# PriceBuddy Setup Script for Ubuntu Server
# Run this after transferring files to your server
#

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}================================${NC}"
echo -e "${BLUE}PriceBuddy Setup${NC}"
echo -e "${BLUE}================================${NC}"
echo ""

# Detect docker compose command
DOCKER_COMPOSE_CMD=""
if docker compose version &> /dev/null; then
    DOCKER_COMPOSE_CMD="docker compose"
elif command -v docker-compose &> /dev/null; then
    DOCKER_COMPOSE_CMD="docker-compose"
else
    echo -e "${RED}Error: Docker Compose is not installed${NC}"
    echo "Install with: sudo apt install docker-compose-plugin"
    exit 1
fi

echo -e "${GREEN}✓ Using: ${DOCKER_COMPOSE_CMD}${NC}"

# Check Tailscale
if ! command -v tailscale &> /dev/null; then
    echo -e "${RED}Error: Tailscale is not installed${NC}"
    exit 1
fi

echo -e "${GREEN}✓ Tailscale found${NC}"
echo ""

# Get Tailscale IP
echo -e "${YELLOW}Getting Tailscale IP...${NC}"
TAILSCALE_IP=$(tailscale ip -4)

if [ -z "$TAILSCALE_IP" ]; then
    echo -e "${RED}Error: Could not get Tailscale IP${NC}"
    exit 1
fi

echo -e "${GREEN}✓ Tailscale IP: ${TAILSCALE_IP}${NC}"
echo ""

# Check if .env exists
if [ ! -f .env ]; then
    echo -e "${YELLOW}Creating .env from example...${NC}"

    if [ ! -f .env.example ]; then
        echo -e "${RED}Error: .env.example not found${NC}"
        exit 1
    fi

    cp .env.example .env
    echo -e "${GREEN}✓ Created .env${NC}"
else
    echo -e "${YELLOW}⚠️  .env already exists, skipping...${NC}"
fi

echo ""

# Update APP_URL in .env
echo -e "${YELLOW}Updating APP_URL in .env...${NC}"
sed -i "s|APP_URL=.*|APP_URL=http://${TAILSCALE_IP}:3000|g" .env
echo -e "${GREEN}✓ Updated APP_URL${NC}"
echo ""

# Generate APP_KEY if empty
if grep -q "APP_KEY=$" .env || grep -q "APP_KEY=\"\"" .env; then
    echo -e "${YELLOW}Generating Laravel APP_KEY...${NC}"

    # Pull image first
    ${DOCKER_COMPOSE_CMD} pull app

    # Generate key
    APP_KEY=$(docker run --rm jez500/pricebuddy:latest php artisan key:generate --show)

    if [ -n "$APP_KEY" ]; then
        sed -i "s|APP_KEY=.*|APP_KEY=${APP_KEY}|g" .env
        echo -e "${GREEN}✓ Generated APP_KEY${NC}"
    else
        echo -e "${RED}Failed to generate APP_KEY${NC}"
        echo "You'll need to generate it manually:"
        echo "  docker run --rm jez500/pricebuddy:latest php artisan key:generate --show"
    fi
else
    echo -e "${GREEN}✓ APP_KEY already set${NC}"
fi

echo ""

# Create directories
echo -e "${YELLOW}Creating required directories...${NC}"
mkdir -p storage database
echo -e "${GREEN}✓ Directories created${NC}"
echo ""

# Check port availability
echo -e "${YELLOW}Checking if port 3000 is available...${NC}"
if sudo ss -tulpn | grep -q ":3000 "; then
    echo -e "${RED}Warning: Port 3000 is already in use${NC}"
    echo "PriceBuddy may fail to start. Check: sudo ss -tulpn | grep 3000"
    read -p "Continue anyway? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
else
    echo -e "${GREEN}✓ Port 3000 is available${NC}"
fi

echo ""

# Pull images
echo -e "${YELLOW}Pulling Docker images...${NC}"
${DOCKER_COMPOSE_CMD} pull
echo -e "${GREEN}✓ Images pulled${NC}"
echo ""

# Start services
echo -e "${YELLOW}Starting PriceBuddy services...${NC}"
${DOCKER_COMPOSE_CMD} up -d
echo -e "${GREEN}✓ Services started${NC}"
echo ""

# Wait for database
echo -e "${YELLOW}Waiting for database to initialize (30 seconds)...${NC}"
sleep 30
echo ""

# Check container status
echo -e "${YELLOW}Checking container status...${NC}"
${DOCKER_COMPOSE_CMD} ps
echo ""

# Verify containers
if ! docker ps | grep -q pricebuddy; then
    echo -e "${RED}Warning: PriceBuddy container may not be running${NC}"
    echo "Check logs: ${DOCKER_COMPOSE_CMD} logs app"
else
    echo -e "${GREEN}✓ PriceBuddy container is running${NC}"
fi

if ! docker ps | grep -q pricebuddy-scraper; then
    echo -e "${RED}Warning: Scraper container may not be running${NC}"
    echo "Check logs: ${DOCKER_COMPOSE_CMD} logs scraper"
else
    echo -e "${GREEN}✓ Scraper container is running${NC}"
fi

echo ""

# Set up Tailscale Serve
echo -e "${YELLOW}================================${NC}"
echo -e "${YELLOW}Setting up HTTPS via Tailscale Serve${NC}"
echo -e "${YELLOW}================================${NC}"
echo ""
echo -e "Enabling HTTPS access on port 8444 (matching Immich on 8443)"
echo ""

if sudo ss -tulpn | grep -q ":8444 "; then
    echo -e "${RED}Warning: Port 8444 is already in use${NC}"
    echo "Skipping Tailscale Serve setup"
    HTTPS_ENABLED=false
else
    echo -e "${YELLOW}Configuring Tailscale Serve...${NC}"
    sudo tailscale serve --bg --https=8444 3000

    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✓ Tailscale Serve enabled on port 8444${NC}"
        echo ""
        echo -e "Checking Tailscale Serve status..."
        tailscale serve status
        echo ""
        HTTPS_ENABLED=true
    else
        echo -e "${RED}Failed to set up Tailscale Serve${NC}"
        echo "You can set it up manually later with:"
        echo "  sudo tailscale serve --bg --https=8444 3000"
        HTTPS_ENABLED=false
    fi
fi

echo ""

# Save connection info
cat > TAILSCALE-INFO.txt <<EOF
PriceBuddy Access Information
==============================

Tailscale IP: ${TAILSCALE_IP}
PriceBuddy URL (HTTPS): https://${TAILSCALE_IP}:8444
PriceBuddy URL (Direct): http://${TAILSCALE_IP}:3000
Immich URL (HTTPS): https://${TAILSCALE_IP}:8443

Deployment Date: $(date)

Default Admin Credentials:
--------------------------
Check your .env file for:
- APP_USER_EMAIL
- APP_USER_PASSWORD

⚠️  CHANGE THESE IMMEDIATELY after first login!

Quick Commands:
---------------
# View logs
${DOCKER_COMPOSE_CMD} logs -f

# Restart service
${DOCKER_COMPOSE_CMD} restart

# Stop service
${DOCKER_COMPOSE_CMD} down

# Start service
${DOCKER_COMPOSE_CMD} up -d

# Check status
docker ps

# Backup database
tar -czf backup.tar.gz database/ storage/
EOF

echo -e "${GREEN}================================${NC}"
echo -e "${GREEN}Setup Complete!${NC}"
echo -e "${GREEN}================================${NC}"
echo ""
echo -e "Access PriceBuddy at:"

if [ "$HTTPS_ENABLED" = true ]; then
    echo -e "${GREEN}https://${TAILSCALE_IP}:8444${NC} (HTTPS) ⭐ Recommended"
    echo -e "${GREEN}http://${TAILSCALE_IP}:3000${NC} (Direct HTTP - fallback)"
else
    echo -e "${GREEN}http://${TAILSCALE_IP}:3000${NC} (Direct HTTP)"
    echo -e "${YELLOW}HTTPS not enabled. Enable with: sudo tailscale serve --bg --https=8444 3000${NC}"
fi

echo ""
echo -e "Verify Immich still works at:"
echo -e "${GREEN}https://${TAILSCALE_IP}:8443${NC} (HTTPS)"
echo ""
echo -e "${YELLOW}⚠️  IMPORTANT: Check your .env file for admin credentials!${NC}"
echo -e "${YELLOW}Default is admin@example.com / admin - CHANGE THIS!${NC}"
echo ""
echo -e "Next steps:"
echo -e "1. Open ${GREEN}https://${TAILSCALE_IP}:8444${NC} in your browser"
echo -e "2. Login with credentials from .env file"
echo -e "3. Change admin password immediately"
echo -e "4. Configure email notifications in Settings"
echo -e "5. Add your first store (Amazon, Flipkart, Myntra)"
echo -e "6. Add products to track"
echo ""
echo -e "Documentation:"
echo -e "- Full guide: ${YELLOW}DEPLOYMENT-GUIDE.md${NC}"
echo -e "- Connection info: ${YELLOW}TAILSCALE-INFO.txt${NC}"
echo ""
echo -e "${GREEN}Happy price tracking!${NC}"
