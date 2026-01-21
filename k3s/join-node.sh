#!/bin/bash
# K3s Worker Node Join Script
# Run this on each worker node to join the cluster

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Check arguments
if [ -z "$1" ] || [ -z "$2" ]; then
    echo -e "${RED}Usage: $0 <K3S_URL> <K3S_TOKEN> [NODE_LABEL]${NC}"
    echo ""
    echo "Example:"
    echo "  $0 https://192.168.1.100:6443 K10abc123..."
    echo "  $0 https://192.168.1.100:6443 K10abc123... worker"
    echo ""
    echo "Get the URL and token from the primary server:"
    echo "  K3S_URL: https://<primary-server-ip>:6443"
    echo "  K3S_TOKEN: cat /var/lib/rancher/k3s/server/node-token"
    exit 1
fi

K3S_URL=$1
K3S_TOKEN=$2
NODE_LABEL=${3:-worker}

echo -e "${GREEN}Joining K3s cluster as worker node...${NC}"
echo -e "  URL: ${K3S_URL}"
echo -e "  Label: ${NODE_LABEL}"

# Install K3s agent
curl -sfL https://get.k3s.io | K3S_URL="$K3S_URL" K3S_TOKEN="$K3S_TOKEN" sh -s - \
    --node-label "node-role=${NODE_LABEL}"

# Wait and check status
sleep 5

if systemctl is-active --quiet k3s-agent; then
    echo -e "${GREEN}Successfully joined the cluster!${NC}"
    echo ""
    echo "Verify on the primary server with:"
    echo "  kubectl get nodes"
else
    echo -e "${RED}Failed to join cluster. Check logs: journalctl -u k3s-agent${NC}"
    exit 1
fi
