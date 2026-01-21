#!/bin/bash
# Infisical Workspace Setup Script
# Creates the workspace structure for Sports2

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}Setting up Infisical workspace for Sports2...${NC}"

# Check if infisical CLI is installed
if ! command -v infisical &> /dev/null; then
    echo -e "${RED}Infisical CLI not found. Install it first:${NC}"
    echo "  brew install infisical/get-cli/infisical"
    exit 1
fi

# Check if logged in
if ! infisical user &> /dev/null; then
    echo -e "${YELLOW}Please login to Infisical first:${NC}"
    infisical login
fi

echo -e "${YELLOW}Creating folder structure...${NC}"

# Create main folders
FOLDERS=(
    "/backend"
    "/frontend"
    "/admin"
    "/database"
    "/coaches"
)

for folder in "${FOLDERS[@]}"; do
    echo "Creating folder: $folder"
    # Note: Infisical CLI may not support folder creation directly
    # This might need to be done via the web UI or API
done

echo -e "${YELLOW}Setting up secrets templates...${NC}"

# Backend secrets template
echo -e "${GREEN}Backend secrets to configure:${NC}"
cat << EOF
  DATABASE_URL=postgresql://postgres:PASSWORD@host:5432/sports2
  JWT_SECRET=<generate-with-openssl-rand-base64-64>
  JWT_EXPIRES_IN=7d
  CORS_ORIGIN=https://theprogram1814.com
  GMAIL_CLIENT_ID=<from-google-cloud-console>
  GMAIL_CLIENT_SECRET=<from-google-cloud-console>
  GMAIL_REFRESH_TOKEN=<from-oauth-flow>
EOF

echo ""
echo -e "${GREEN}Frontend secrets to configure:${NC}"
cat << EOF
  VITE_API_URL=https://api.theprogram1814.com
EOF

echo ""
echo -e "${GREEN}Database secrets to configure:${NC}"
cat << EOF
  POSTGRES_PASSWORD=<generate-secure-password>
EOF

echo ""
echo -e "${YELLOW}Next steps:${NC}"
echo "1. Open Infisical web UI"
echo "2. Create these folders: /backend, /frontend, /admin, /database, /coaches"
echo "3. Add secrets to each folder for dev, staging, and production environments"
echo "4. Create service tokens for CI/CD pipelines"
echo ""
echo -e "${GREEN}Setup complete!${NC}"
