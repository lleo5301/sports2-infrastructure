#!/bin/bash
# K3s Primary Server Installation Script
# This script installs K3s on the primary/control-plane server

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}Installing K3s on primary server...${NC}"

# Install K3s with hardened configuration
curl -sfL https://get.k3s.io | sh -s - \
    --disable traefik \
    --write-kubeconfig-mode 644 \
    --tls-san "$(hostname -I | awk '{print $1}')" \
    --node-label "node-role=control-plane"

# Wait for K3s to be ready
echo -e "${YELLOW}Waiting for K3s to be ready...${NC}"
sleep 10

# Check if K3s is running
if systemctl is-active --quiet k3s; then
    echo -e "${GREEN}K3s is running!${NC}"
else
    echo -e "${RED}K3s failed to start. Check logs: journalctl -u k3s${NC}"
    exit 1
fi

# Install Traefik with custom configuration (better control)
echo -e "${YELLOW}Installing Traefik ingress controller...${NC}"
kubectl apply -f https://raw.githubusercontent.com/traefik/traefik/v2.10/docs/content/reference/dynamic-configuration/kubernetes-crd-definition-v1.yml

cat <<EOF | kubectl apply -f -
apiVersion: helm.cattle.io/v1
kind: HelmChart
metadata:
  name: traefik
  namespace: kube-system
spec:
  repo: https://traefik.github.io/charts
  chart: traefik
  targetNamespace: kube-system
  valuesContent: |-
    dashboard:
      enabled: false
    ports:
      web:
        redirectTo:
          port: websecure
      websecure:
        tls:
          enabled: true
    ingressRoute:
      dashboard:
        enabled: false
EOF

# Install cert-manager for automatic SSL
echo -e "${YELLOW}Installing cert-manager...${NC}"
kubectl apply -f https://github.com/cert-manager/cert-manager/releases/download/v1.13.0/cert-manager.yaml

# Wait for cert-manager
sleep 30

# Create ClusterIssuer for Let's Encrypt
cat <<EOF | kubectl apply -f -
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: letsencrypt-prod
spec:
  acme:
    server: https://acme-v02.api.letsencrypt.org/directory
    email: admin@theprogram1814.com
    privateKeySecretRef:
      name: letsencrypt-prod
    solvers:
    - http01:
        ingress:
          class: traefik
EOF

# Display join token for worker nodes
echo ""
echo -e "${GREEN}=== K3s Installation Complete ===${NC}"
echo ""
echo -e "${YELLOW}To add worker nodes, run this on each worker:${NC}"
echo ""
echo "curl -sfL https://get.k3s.io | K3S_URL=https://$(hostname -I | awk '{print $1}'):6443 K3S_TOKEN=$(cat /var/lib/rancher/k3s/server/node-token) sh -"
echo ""
echo -e "${YELLOW}Node token:${NC}"
cat /var/lib/rancher/k3s/server/node-token
echo ""
echo -e "${YELLOW}Kubeconfig location:${NC} /etc/rancher/k3s/k3s.yaml"
echo ""
echo -e "${GREEN}To use kubectl locally, copy the kubeconfig:${NC}"
echo "scp root@$(hostname -I | awk '{print $1}'):/etc/rancher/k3s/k3s.yaml ~/.kube/config"
