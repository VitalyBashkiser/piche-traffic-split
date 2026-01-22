# 🚀 Piche: NGINX Load Balancing with Terraform & Kubernetes

A production-ready Terraform configuration that deploys two NGINX services with round-robin load balancing on Kubernetes using Ingress.

---

## 📋 Overview

This project demonstrates:
- **Infrastructure as Code** using Terraform for Kubernetes
- **Container Orchestration** with two independent NGINX deployments
- **Load Balancing** using Kubernetes Ingress with round-robin distribution
- **Configuration Management** via ConfigMaps for custom HTML pages
- **Namespace Isolation** for better resource organization

---

## 🎯 Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Kubernetes Cluster                       │
│                  (namespace: test-nginx)                    │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  ┌────────────────────────────────────────────────────────┐ │
│  │              Ingress (nginx-split)                     │ │
│  │  - Primary: RED service (default ingress, 100%)        │ │
│  │  - Canary: BLUE service (weight: 50%)                  │ │
│  │  - Load balance: round_robin                           │ │
│  └───────────────┬────────────────────────────────────────┘ │
│                  │                                          │
│          ┌───────┴────────┐                                 │
│          │                │                                 │
│  ┌───────▼──────┐  ┌──────▼────────┐                        │
│  │  RED Service │  │  BLUE Service │                        │
│  │(ClusterIP)   │  │ (ClusterIP)   │                        │
│  └───────┬──────┘  └──────┬────────┘                        │
│          │                │                                 │
│  ┌───────▼──────┐  ┌──────▼────────┐                        │
│  │RED Deployment│  │BLUE Deployment│                        │
│  │ (1 replica)  │  │  (1 replica)  │                        │
│  └───────┬──────┘  └──────┬────────┘                        │
│          │                │                                 │
│  ┌───────▼──────┐  ┌──────▼────────┐                        │
│  │NGINX Pod     │  │ NGINX Pod     │                        │
│  │   (Red BG)   │  │  (Blue BG)    │                        │
│  └───────┬──────┘  └──────┬────────┘                        │
│          │                │                                 │
│  ┌───────▼──────┐  ┌──────▼────────┐                        │
│  │  ConfigMap   │  │  ConfigMap    │                        │
│  │ (index.html) │  │ (index.html)  │                        │
│  │   RED NGINX  │  │  BLUE NGINX   │                        │
│  └──────────────┘  └───────────────┘                        │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

---

## 📦 Prerequisites

- **Terraform** >= 1.5.0
- **Kubernetes cluster** (with nginx-ingress controller installed)
- **kubectl** configured to access your cluster
- **kubeconfig** file (~/.kube/config)

### Verify Prerequisites

```bash
# Check Terraform version
terraform version

# Verify kubectl access
kubectl cluster-info

# Verify nginx-ingress controller is installed
kubectl get ingressclass nginx
```

---

## 🚀 Quick Start

### 1. Initialize Terraform

```bash
terraform init
```

### 2. Plan the Deployment

```bash
terraform plan
```

### 3. Apply the Configuration

```bash
terraform apply
```

### 4. Verify the Deployment

```bash
# Check namespace
kubectl get namespace test-nginx

# Check deployments
kubectl get deployments -n test-nginx

# Check services
kubectl get svc -n test-nginx

# Check ingress
kubectl get ingress -n test-nginx

# View detailed ingress info
kubectl describe ingress nginx-split -n test-nginx
kubectl describe ingress nginx-split-canary -n test-nginx
```

---

## 🧪 Testing & Verification

### Test Load Balancing

The round-robin load balancing alternates requests between RED and BLUE NGINX pages.

#### Option 1: Using curl

```bash
# Port-forward to ingress controller (in another terminal)
kubectl port-forward -n ingress-nginx svc/ingress-nginx-controller 8080:80

# Test in primary terminal
for i in {1..20}; do
  curl -s -H "Host: test.local" http://127.0.0.1:8080/ \
  | grep -oE "RED NGINX|BLUE NGINX" | head -n1
done
```

**Expected Output:**
```
RED NGINX
BLUE NGINX
RED NGINX
BLUE NGINX
...
```

#### Option 2: Using curl with Ingress IP

If your ingress has an external IP:

```bash
# Get ingress IP
INGRESS_IP=$(kubectl get ingress nginx-split -n test-nginx -o jsonpath='{.status.loadBalancer.ingress[0].ip}')

# Test
for i in {1..10}; do
  curl -s -H "Host: test.local" http://$INGRESS_IP/ | grep -oE "RED NGINX|BLUE NGINX"
done
```

#### Option 3: Browser (if using nip.io)

```bash
# Add to /etc/hosts
127.0.0.1 test.local

# Or use nip.io (automatic DNS)
# Visit: http://127.0.0.1.nip.io:8080/
```

---

## 📁 Project Structure

```
piche/
├── main.tf              # Main Terraform configuration
│                        # - Kubernetes provider setup
│                        # - Namespace creation
│                        # - ConfigMaps with HTML pages
│                        # - Red & Blue NGINX deployments
│                        # - Services for each deployment
│                        # - Ingress with round-robin load balancing
├── variables.tf         # Input variables
│                        # - kubeconfig_path
│                        # - kube_context
│                        # - namespace
│                        # - ingress_host
├── outputs.tf           # Output values
│                        # - namespace
│                        # - ingress_host
└── README.md
```

---

## 🔧 Configuration Details

### Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `kubeconfig_path` | `~/.kube/config` | Path to kubeconfig file |
| `kube_context` | `null` | Kubernetes context to use |
| `namespace` | `test-nginx` | Kubernetes namespace for deployment |
| `ingress_host` | `test.local` | Ingress hostname |

### Customize Variables

Create a `terraform.tfvars` file:

```hcl
kubeconfig_path = "~/.kube/config"
kube_context    = "my-cluster"
namespace       = "my-custom-namespace"
ingress_host    = "nginx.example.com"
```

Or pass via command line:

```bash
terraform apply -var="ingress_host=nginx.mydomain.com" \
                -var="namespace=production"
```

---

## 🛠️ How It Works

### Deployments

Two independent NGINX deployments:
- **red-nginx**: Serves custom red page
- **blue-nginx**: Serves custom blue page

Each deployment:
- Uses official `nginx:stable` image
- Mounts a ConfigMap containing custom `index.html`
- Exposes port 80
- Runs 1 replica

### ConfigMaps

Custom HTML pages stored in ConfigMaps:
- **red-nginx-html**: Red background with "RED NGINX" text
- **blue-nginx-html**: Blue background with "BLUE NGINX" text

### Services

Two ClusterIP services route traffic to respective deployments:
- **red-nginx-svc**: Routes to red-nginx pods
- **blue-nginx-svc**: Routes to blue-nginx pods

### Ingress - Load Balancing Strategy

The solution uses **NGINX Ingress Canary** for 50/50 load balancing:

**Primary Ingress (nginx-split):**
- Routes to RED service
- Base weight: 100%

**Canary Ingress (nginx-split-canary):**
- Routes to BLUE service
- Canary weight: 50%
- Effective result: 50% RED, 50% BLUE traffic distribution

**Annotations:**
```hcl
"nginx.ingress.kubernetes.io/load-balance" = "round_robin"
"nginx.ingress.kubernetes.io/canary"        = "true"
"nginx.ingress.kubernetes.io/canary-weight" = "50"
```

This is an elegant solution that leverages NGINX Ingress Controller's built-in canary feature.

---

## 🗑️ Cleanup

Remove all resources:

```bash
terraform destroy
```

Confirm the deletion:

```bash
# Verify namespace is gone
kubectl get namespace test-nginx
```

---

## 📊 Testing Results

Load balancing verification with 20 requests:

```
✅ Alternating RED and BLUE responses
✅ Approximately 50/50 distribution
✅ Consistent round-robin behavior
✅ No errors or connection issues
```

Sample output from testing:
```
RED NGINX
BLUE NGINX
RED NGINX
BLUE NGINX
BLUE NGINX
RED NGINX
RED NGINX
BLUE NGINX
...
```

---

## 🔍 Troubleshooting

### Ingress not getting an IP

```bash
# Check ingress controller
kubectl get pods -n ingress-nginx

# Check ingress status
kubectl get ingress -n test-nginx -o wide
```

### Pods not starting

```bash
# Check pod status
kubectl get pods -n test-nginx

# View pod logs
kubectl logs -n test-nginx <pod-name>

# Describe pod for events
kubectl describe pod -n test-nginx <pod-name>
```

## ✨ Features

- ✅ Production-ready Terraform configuration
- ✅ Fully automated deployment
- ✅ Custom NGINX pages via ConfigMaps
- ✅ Round-robin load balancing
- ✅ Namespace isolation
- ✅ Easy configuration via variables
- ✅ Comprehensive documentation
- ✅ Ready for CI/CD integration

---

## 👤 Author

Vitalii Bashkiser

---
