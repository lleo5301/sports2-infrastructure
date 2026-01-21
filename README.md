# Sports2 Infrastructure (K3s)

Kubernetes-based infrastructure for the Sports2 platform using K3s, Helm, and Infisical.

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│                    K3s Cluster                               │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐          │
│  │   Server 1  │  │   Server 2  │  │   Server 3  │          │
│  │  (Primary)  │  │  (Worker)   │  │  (Worker)   │          │
│  └─────────────┘  └─────────────┘  └─────────────┘          │
│                                                              │
│  ┌─────────────────────────────────────────────────────┐    │
│  │  Main Platform (namespace: default)                  │    │
│  │  - Backend API                                       │    │
│  │  - Frontend App                                      │    │
│  │  - Landing Page                                      │    │
│  │  - PostgreSQL                                        │    │
│  └─────────────────────────────────────────────────────┘    │
│                                                              │
│  ┌──────────────────┐  ┌──────────────────┐                 │
│  │ Coach Smith      │  │ Coach Jones      │  ...            │
│  │ (namespace)      │  │ (namespace)      │                 │
│  │ - Backend        │  │ - Backend        │                 │
│  │ - Frontend       │  │ - Frontend       │                 │
│  │ - PostgreSQL     │  │ - PostgreSQL     │                 │
│  └──────────────────┘  └──────────────────┘                 │
└─────────────────────────────────────────────────────────────┘
```

## Prerequisites

- 3+ bare metal servers (Ubuntu 22.04 recommended)
- Domain with DNS access (e.g., theprogram1814.com)
- Infisical account and workspace
- Helm 3.x installed locally
- kubectl installed locally

## Quick Start

### 1. Set Up K3s Cluster

On the **primary server**:

```bash
# Install K3s with Traefik and cert-manager
./k3s/install.sh
```

On **each worker server**:

```bash
# Get the join command from primary server output, then run:
./k3s/join-node.sh https://<primary-ip>:6443 <token>
```

### 2. Configure Infisical

```bash
# Set up workspace structure
./infisical/setup-workspace.sh

# Add secrets via Infisical web UI:
# - /backend: DATABASE_URL, JWT_SECRET, etc.
# - /frontend: VITE_API_URL
# - /database: POSTGRES_PASSWORD
```

### 3. Deploy Main Platform

```bash
# Staging
helm upgrade --install sports2 ./helm/sports2 \
  -f ./helm/sports2/values-staging.yaml

# Production
helm upgrade --install sports2 ./helm/sports2 \
  -f ./helm/sports2/values-production.yaml
```

### 4. Provision Coach Instances

```bash
# Create a new coach tenant
./scripts/provision-coach.sh coach_smith "Coach Smith" smith.theprogram1814.com

# List all coaches
kubectl get namespaces -l tenant

# Destroy a coach instance
./scripts/destroy-coach.sh coach_smith
```

## Directory Structure

```
infrastructure-k3s/
├── k3s/
│   ├── install.sh          # Primary server setup
│   └── join-node.sh        # Worker node join script
├── helm/
│   ├── sports2/            # Main platform chart
│   │   ├── Chart.yaml
│   │   ├── values.yaml
│   │   ├── values-staging.yaml
│   │   ├── values-production.yaml
│   │   └── templates/
│   └── coach-instance/     # Per-coach tenant chart
│       ├── Chart.yaml
│       ├── values.yaml
│       └── templates/
├── infisical/
│   └── setup-workspace.sh  # Infisical setup
├── scripts/
│   ├── provision-coach.sh  # Create coach instance
│   └── destroy-coach.sh    # Remove coach instance
└── README.md
```

## Common Operations

### Scaling

```bash
# Scale backend replicas
kubectl scale deployment sports2-backend --replicas=3

# Scale coach instance
kubectl scale deployment coach_smith-backend -n coach_smith --replicas=2
```

### Viewing Logs

```bash
# Main platform logs
kubectl logs -l app=backend -f

# Coach instance logs
kubectl logs -n coach_smith -l app=backend -f
```

### Database Access

```bash
# Main database
kubectl exec -it sports2-postgresql-0 -- psql -U postgres -d sports2

# Coach database
kubectl exec -it coach_smith-postgres-0 -n coach_smith -- psql -U postgres -d sports2
```

### Rollback

```bash
# View Helm history
helm history sports2

# Rollback to previous version
helm rollback sports2 1
```

## Updating Images

```bash
# Update main platform
helm upgrade sports2 ./helm/sports2 \
  --set backend.image.tag=v1.2.3 \
  --set frontend.image.tag=v1.2.3

# Update all coach instances
for ns in $(kubectl get namespaces -l tenant -o name | cut -d/ -f2); do
  helm upgrade $ns ./helm/coach-instance \
    --namespace $ns \
    --set backend.image.tag=v1.2.3 \
    --reuse-values
done
```

## Troubleshooting

### Pods not starting

```bash
# Check pod status
kubectl describe pod <pod-name>

# Check events
kubectl get events --sort-by='.lastTimestamp'
```

### SSL certificate issues

```bash
# Check cert-manager
kubectl get certificates
kubectl describe certificate sports2-tls

# Check certificate requests
kubectl get certificaterequests
```

### Ingress not working

```bash
# Check Traefik
kubectl logs -n kube-system -l app.kubernetes.io/name=traefik

# Check ingress
kubectl describe ingress sports2-ingress
```

## Backup & Restore

### Database Backup

```bash
# Backup main database
kubectl exec sports2-postgresql-0 -- pg_dump -U postgres sports2 > backup.sql

# Backup coach database
kubectl exec -n coach_smith coach_smith-postgres-0 -- pg_dump -U postgres sports2 > coach_smith_backup.sql
```

### Database Restore

```bash
# Restore
kubectl exec -i sports2-postgresql-0 -- psql -U postgres sports2 < backup.sql
```

## Security Notes

- All secrets are managed via Infisical
- Network policies isolate coach namespaces
- TLS is enforced via cert-manager and Let's Encrypt
- Resource quotas prevent noisy neighbors

## Support

For issues:
1. Check pod logs and events
2. Verify Infisical secrets are synced
3. Check DNS and certificate status
