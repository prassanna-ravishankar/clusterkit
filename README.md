# ClusterKit

Shared infrastructure for Cloudflare and Google Cloud.

ClusterKit manages DNS, shared networking, Cloud SQL, GKE, account credentials and project resources such as D1, KV, R2, Queues, Access and Worker routes. The application repositories deploy Workers and manage their Durable Objects, bindings, schedules and runtime secrets. The Google architecture below covers the GKE side.

## Cloudflare billing

With `OP_SERVICE_ACCOUNT_TOKEN` set for Hermes, run the read-only account report locally.

```sh
uv run scripts/cf_billing.py
uv run scripts/cf_billing.py --from 2026-11-24 --to 2026-12-24
```

The report shows recent invoice balances, subscriptions and metered charges grouped by billing period and currency. Dates select usage only. Include the cycle start. The default response can span two periods. Check the exclusive end date for reporting lag.

Use the invoice for the amount due. Usage can already be included in the invoice. The report sums daily BilledCost before rounding and omits zero-cost services. It cannot attribute charges to individual Workers or include bills from other providers. Keep output private.

The account token has Billing Read only. The script resolves it from Hermes at runtime. Run offline tests with `uv run --with onepassword-sdk --with httpx python -m unittest discover -s scripts`.

## GKE architecture

```
┌─────────────────┐
│   Cloudflare    │  DNS: app.yourdomain.com → Cloudflare edge (proxied)
│  CDN / WAF      │  SSL terminated at Cloudflare (Full Strict mode)
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  Gateway API    │  Shared Gateway (1 IP, multiple apps)
│  (GKE Gateway)  │  Origin CA wildcard cert, hostname routing
└────────┬────────┘
         │
         ├──→ HTTPRoute (app1.domain.com) ──→ Service ──→ Pods
         ├──→ HTTPRoute (app2.domain.com) ──→ Service ──→ Pods
         └──→ HTTPRoute (staging.app.com)  ──→ Service ──→ Pods (different namespace)
```

## Quick Start

### Prerequisites

- Google Cloud account with billing enabled
- Cloudflare account with a domain
- Tools: `gcloud`, `kubectl`, `terraform`

### 1. Bootstrap Infrastructure

```bash
git clone https://github.com/yourusername/clusterkit
cd clusterkit/terraform
gcloud auth login
gcloud config set project YOUR_PROJECT_ID
terraform init
terraform apply -var="project_id=YOUR_PROJECT_ID"
```

### 2. Configure ExternalDNS

```bash
helm repo add external-dns https://kubernetes-sigs.github.io/external-dns/
helm upgrade --install external-dns external-dns/external-dns \
  --namespace external-dns --create-namespace \
  -f docs/external-dns-values.yaml \
  --set cloudflare.apiToken=YOUR_CLOUDFLARE_TOKEN
```

### 3. Deploy an App

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: myapp
  namespace: clusterkit
spec:
  replicas: 1
  selector:
    matchLabels:
      app: myapp
  template:
    metadata:
      labels:
        app: myapp
    spec:
      nodeSelector:
        cloud.google.com/gke-spot: "true"
      containers:
      - name: app
        image: nginx:alpine
        ports:
        - containerPort: 80
---
apiVersion: v1
kind: Service
metadata:
  name: myapp
  namespace: clusterkit
spec:
  selector:
    app: myapp
  ports:
  - port: 80
    targetPort: 80
---
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: myapp-prod
  namespace: clusterkit
  annotations:
    external-dns.alpha.kubernetes.io/cloudflare-proxied: "true"
spec:
  parentRefs:
  - name: clusterkit-gateway
    namespace: clusterkit
  hostnames:
  - "myapp.yourdomain.com"
  rules:
  - backendRefs:
    - name: myapp
      port: 80
```

```bash
kubectl apply -f myapp.yaml
```

Your app is live at `https://myapp.yourdomain.com` — SSL and DNS are automatic.

## Project Structure

```
terraform/
├── main.tf                 # Cluster, Gateway, Origin CA certs, Cloud SQL
├── dns.tf                  # Cloudflare DNS (email, verification only)
├── modules/                # Reusable Terraform modules
└── projects/               # Per-app resources (databases, buckets)
docs/
├── app-integration.md      # Guide for app developers
├── maintenance.md          # Operator guide (adding domains, troubleshooting)
└── external-dns-values.yaml
scripts/
├── health-check.sh         # Validate Gateway, routes, DNS, SSL, Cloud SQL
└── bootstrap-backend.sh    # Create GCS bucket for Terraform remote state
```

## Documentation

- **[Application Integration Guide](docs/app-integration.md)** — deploying apps to ClusterKit
- **[Maintenance Guide](docs/maintenance.md)** — operations, adding domains, troubleshooting

## License

MIT
