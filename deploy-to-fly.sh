#!/bin/bash

# Gari Vapor App - Fly.io Deployment Script
# This script automates the deployment process to Fly.io

set -e  # Exit on error

echo "🚀 Gari Vapor App - Fly.io Deployment"
echo "======================================"
echo ""

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Check if flyctl is installed
if ! command -v flyctl &> /dev/null; then
    echo -e "${RED}❌ flyctl is not installed${NC}"
    echo ""
    echo "Install it with:"
    echo "  macOS:   brew install flyctl"
    echo "  Linux:   curl -L https://fly.io/install.sh | sh"
    echo "  Windows: iwr https://fly.io/install.ps1 -useb | iex"
    echo ""
    exit 1
fi

echo -e "${GREEN}✓${NC} flyctl is installed"

# Check if user is logged in
if ! flyctl auth whoami &> /dev/null; then
    echo -e "${YELLOW}⚠${NC}  Not logged in to Fly.io"
    echo "Running: flyctl auth login"
    flyctl auth login
fi

echo -e "${GREEN}✓${NC} Authenticated with Fly.io"
echo ""

# Ask for app name
read -p "Enter your app name [gari]: " APP_NAME
APP_NAME=${APP_NAME:-gari}

# Ask for region
echo ""
echo "Common regions:"
echo "  iad - Ashburn, Virginia (US)"
echo "  lax - Los Angeles, California (US)"
echo "  lhr - London, United Kingdom"
echo "  fra - Frankfurt, Germany"
echo "  syd - Sydney, Australia"
read -p "Enter region [iad]: " REGION
REGION=${REGION:-iad}

# Ask if they want to create a new database
echo ""
read -p "Create new PostgreSQL database? (y/n) [y]: " CREATE_DB
CREATE_DB=${CREATE_DB:-y}

if [[ $CREATE_DB == "y" ]]; then
    DB_NAME="${APP_NAME}-db"
    echo ""
    echo -e "${BLUE}Creating PostgreSQL database: ${DB_NAME}${NC}"
    
    flyctl postgres create \
        --name ${DB_NAME} \
        --region ${REGION} \
        --initial-cluster-size 1 \
        --vm-size shared-cpu-1x \
        --volume-size 10 || {
        echo -e "${YELLOW}⚠${NC}  Database might already exist, continuing..."
    }
    
    echo -e "${GREEN}✓${NC} Database created/verified"
fi

# Launch app
echo ""
echo -e "${BLUE}Initializing Fly.io app...${NC}"

# Update fly.toml with app name
sed -i.bak "s/^app = .*/app = \"${APP_NAME}\"/" fly.toml
sed -i.bak "s/^primary_region = .*/primary_region = \"${REGION}\"/" fly.toml
rm -f fly.toml.bak

echo -e "${GREEN}✓${NC} Updated fly.toml"

# Create app if it doesn't exist
flyctl apps create ${APP_NAME} --org personal || {
    echo -e "${YELLOW}⚠${NC}  App might already exist, continuing..."
}

# Attach database
if [[ $CREATE_DB == "y" ]]; then
    echo ""
    echo -e "${BLUE}Attaching database to app...${NC}"
    flyctl postgres attach ${DB_NAME} --app ${APP_NAME} || {
        echo -e "${YELLOW}⚠${NC}  Database might already be attached"
    }
    echo -e "${GREEN}✓${NC} Database attached"
fi

# Set secrets
echo ""
echo -e "${BLUE}Setting environment variables...${NC}"

# Generate JWT secret
JWT_SECRET=$(openssl rand -base64 32)

flyctl secrets set \
    JWT_SECRET="${JWT_SECRET}" \
    AUTO_MIGRATE=true \
    MIN_BID_INCREMENT=100 \
    BID_RATE_LIMIT_MS=500 \
    SEED_DUMMY_DATA=false \
    --app ${APP_NAME}

echo -e "${GREEN}✓${NC} Secrets configured"

# Deploy
echo ""
echo -e "${BLUE}Deploying application...${NC}"
echo "This may take several minutes..."
echo ""

flyctl deploy --app ${APP_NAME}

# Check status
echo ""
echo -e "${GREEN}✓${NC} Deployment complete!"
echo ""
echo "======================================"
echo -e "${GREEN}🎉 Your app is deployed!${NC}"
echo "======================================"
echo ""
echo "App URL: https://${APP_NAME}.fly.dev"
echo "Health Check: https://${APP_NAME}.fly.dev/health"
echo "OpenAPI: https://${APP_NAME}.fly.dev/openapi"
echo ""
echo "Useful commands:"
echo "  View logs:      flyctl logs --app ${APP_NAME}"
echo "  Check status:   flyctl status --app ${APP_NAME}"
echo "  SSH into app:   flyctl ssh console --app ${APP_NAME}"
echo "  Restart app:    flyctl apps restart ${APP_NAME}"
echo "  Open in browser: flyctl open --app ${APP_NAME}"
echo ""
echo "Database:"
echo "  Console:        flyctl postgres connect --app ${DB_NAME}"
echo "  DB Status:      flyctl status --app ${DB_NAME}"
echo ""
echo "For more information, see FLY_DEPLOYMENT_GUIDE.md"
echo ""








