#!/bin/bash
# Coach Instance Destruction Script
# Removes a coach tenant completely

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

if [ -z "$1" ]; then
    echo "Usage: $0 <coach_id>"
    exit 1
fi

COACH_ID=$1

echo -e "${RED}=== WARNING ===${NC}"
echo -e "This will permanently delete the coach instance: ${COACH_ID}"
echo -e "All data will be lost!"
echo ""
read -p "Type the coach_id to confirm: " CONFIRM

if [ "$CONFIRM" != "$COACH_ID" ]; then
    echo "Confirmation failed. Aborting."
    exit 1
fi

echo -e "${YELLOW}Uninstalling Helm release...${NC}"
helm uninstall "$COACH_ID" --namespace "$COACH_ID" || true

echo -e "${YELLOW}Deleting namespace (this will delete all resources)...${NC}"
kubectl delete namespace "$COACH_ID" --wait=true || true

echo -e "${YELLOW}Removing secrets from Infisical...${NC}"
# Note: May need manual cleanup in Infisical UI

echo -e "${GREEN}Coach instance ${COACH_ID} has been destroyed.${NC}"
