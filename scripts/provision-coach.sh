#!/bin/bash
# Coach Instance Provisioning Script
# Creates an isolated tenant for a coach using Helm and Infisical

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HELM_DIR="$SCRIPT_DIR/../helm/coach-instance"

print_usage() {
    echo "Usage: $0 <coach_id> <coach_name> <domain>"
    echo ""
    echo "Arguments:"
    echo "  coach_id    Unique identifier (lowercase, no spaces, e.g., 'coach_smith')"
    echo "  coach_name  Display name (e.g., 'Coach Smith')"
    echo "  domain      Domain for the instance (e.g., 'smith.theprogram1814.com')"
    echo ""
    echo "Example:"
    echo "  $0 coach_smith 'Coach Smith' smith.theprogram1814.com"
}

if [ -z "$1" ] || [ -z "$2" ] || [ -z "$3" ]; then
    print_usage
    exit 1
fi

COACH_ID=$1
COACH_NAME=$2
DOMAIN=$3

echo -e "${GREEN}=== Provisioning Coach Instance ===${NC}"
echo -e "  Coach ID: ${COACH_ID}"
echo -e "  Coach Name: ${COACH_NAME}"
echo -e "  Domain: ${DOMAIN}"
echo ""

# Check prerequisites
command -v helm >/dev/null 2>&1 || { echo -e "${RED}helm is required but not installed.${NC}" >&2; exit 1; }
command -v kubectl >/dev/null 2>&1 || { echo -e "${RED}kubectl is required but not installed.${NC}" >&2; exit 1; }
command -v infisical >/dev/null 2>&1 || { echo -e "${RED}infisical is required but not installed.${NC}" >&2; exit 1; }

# Generate secrets
echo -e "${YELLOW}Generating secrets...${NC}"
DB_PASSWORD=$(openssl rand -base64 24 | tr -dc 'a-zA-Z0-9' | head -c 24)
JWT_SECRET=$(openssl rand -base64 64 | tr -dc 'a-zA-Z0-9' | head -c 64)

# Store secrets in Infisical
echo -e "${YELLOW}Storing secrets in Infisical...${NC}"
infisical secrets set DB_PASSWORD="$DB_PASSWORD" --env=production --path="/coaches/$COACH_ID" 2>/dev/null || true
infisical secrets set JWT_SECRET="$JWT_SECRET" --env=production --path="/coaches/$COACH_ID" 2>/dev/null || true

# Create Kubernetes secret
echo -e "${YELLOW}Creating Kubernetes namespace and secrets...${NC}"
kubectl create namespace "$COACH_ID" --dry-run=client -o yaml | kubectl apply -f -

kubectl create secret generic "${COACH_ID}-secrets" \
    --namespace="$COACH_ID" \
    --from-literal=DB_PASSWORD="$DB_PASSWORD" \
    --from-literal=JWT_SECRET="$JWT_SECRET" \
    --dry-run=client -o yaml | kubectl apply -f -

# Deploy with Helm
echo -e "${YELLOW}Deploying with Helm...${NC}"
helm upgrade --install "$COACH_ID" "$HELM_DIR" \
    --namespace "$COACH_ID" \
    --set coachId="$COACH_ID" \
    --set coachName="$COACH_NAME" \
    --set ingress.host="$DOMAIN" \
    --wait \
    --timeout 5m

# Wait for pods
echo -e "${YELLOW}Waiting for pods to be ready...${NC}"
kubectl wait --namespace "$COACH_ID" \
    --for=condition=ready pod \
    --selector=tenant="$COACH_ID" \
    --timeout=120s || true

echo ""
echo -e "${GREEN}=== Coach Instance Provisioned ===${NC}"
echo -e "  URL: https://${DOMAIN}"
echo -e "  Namespace: ${COACH_ID}"
echo ""
echo -e "${YELLOW}To check status:${NC}"
echo "  kubectl get pods -n $COACH_ID"
echo "  kubectl get ingress -n $COACH_ID"
echo ""
echo -e "${YELLOW}To view logs:${NC}"
echo "  kubectl logs -n $COACH_ID -l app=backend -f"
