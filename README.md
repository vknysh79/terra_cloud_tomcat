# 📋 k8s-project Description

## 🎯 Project Overall Goal

This is a fully-functional project deployment of the **tomcat-app** on the **AWS** cloud platform. The project demonstrates production-ready infrastructure using modern DevOps practices, including:
- Infrastructure as Code (Terraform)
- Containerization (Docker)
- Container Orchestration (Kubernetes/EKS)
- GitOps Automation (ArgoCD)
- Monitoring and Logging (Prometheus/Grafana)
- Certificate Management (Cert-Manager)
- Dynamic DNS Updates (ExternalDNS)

---

## 📁 Project Structure

### 1. **`bootstrap/`** - Terraform State Initialization
Separate directory for creating backend infrastructure (state storage).

**Files:**
- `main.tf` - Creates S3 bucket and DynamoDB table for storing Terraform state
- `variables.tf` - Configuration variables (bucket name, region, etc.)
- `backend.tf` - Backend configuration

**What it does:**
- ✅ Creates S3 bucket for storing `.tfstate` files (with encryption)
- ✅ Enables S3 bucket versioning for version rollback
- ✅ Blocks public access to bucket (security)
- ✅ Creates DynamoDB table for state locking (prevents simultaneous changes)

**When to run:** Once at the beginning for preparation

---

### 2. **`deployment/`** - Main Infrastructure and Applications

#### 📂 **`deployment/terraform/`** - AWS Infrastructure

**Files:**
- `providers.tf` - Terraform providers configuration (AWS)
- `locals.tf` - Local variables (cluster name, region, domain)
- `vpc.tf` - Virtual Private Cloud configuration
- `eks.tf` - Kubernetes cluster configuration (EKS)
- `pod-identities.tf` - IAM roles and OIDC for pods
- `outputs.tf` - Output values (resource names, endpoints)

**What gets created:**
1. **VPC (Virtual Private Cloud)**
   - CIDR block: `10.0.0.0/16`
   - 3 public subnets (for load balancers)
   - 3 private subnets (for Kubernetes pods)
   - Distributed across 3 Availability Zones (high availability)
   - NAT Gateway for outgoing traffic from private subnets

2. **EKS Cluster (Kubernetes)**
   - Version: 1.34
   - Managed nodes: t3.medium (minimum 1, maximum 3)
   - Auto-scaling
   - Enabled add-ons: CoreDNS, VPC-CNI, Kube-proxy, EKS Pod Identity

3. **IAM Pod Identities** for applications:
   - **Cert-Manager** - Route53 access for DNS validation
   - **ExternalDNS** - Route53 access for DNS record updates
   - **GitHub Actions** - Access for CI/CD (Terraform and ECR push)

4. **Network Rules (Security Groups)**
   - HTTP traffic allowed between nodes
   - Ports 80 and 8080 allowed

---

#### 📂 **`deployment/helm-values/`** - Application Configurations

**NGINX Ingress** (`nginx-ingress.yaml`)
- Network Load Balancer for traffic balancing
- ExternalDNS integration for automatic DNS updates

**ArgoCD** (`argocd.yaml`)
- GitOps tool for deployment management
- Domain: `argocd.eks.mysite.com`
- TLS certificates via Cert-Manager
- Ingress via NGINX

**Cert-Manager** (`cert-manager.yaml`)
- SSL/TLS certificate management
- Let's Encrypt integration

**ExternalDNS** (`external-dns.yaml`)
- Automatic Route53 DNS record updates
- Kubernetes Ingress resource synchronization

**Prometheus & Grafana** (monitoring)
- Cluster metrics collection
- Grafana dashboard visualization

---

#### 📂 **`deployment/apps/`** - Kubernetes Application Manifests
**`application.yaml`** - Tomcat Application Deployment
```yaml
- Deployment: 1 container replica with ECR image
- Service (ClusterIP):
  - Port 80 → 3000 (HTTP)
  - Port 8086 → 3000 (alternative)
- Ingress: traffic routing via NGINX
```

---

#### 📂 **`deployment/argo-cd/`** - GitOps Configuration

**`apps-argo.yaml`** - ArgoCD Application
```yaml
- Synchronizes GitHub repository: /deployment/apps
- Automatically updates application on code changes
- Includes automatic cleanup (prune) and self-healing (selfHeal)
```

---

#### 📂 **`deployment/cert-mgr/`** - Certificates

**`issuer.yaml`** - ClusterIssuer for Let's Encrypt
```yaml
- ACME provider: Let's Encrypt
- DNS validation via Route53
- HTTP validation via NGINX Ingress
- Domain: eks.tomcat.com
```

---

#### 📂 **`deployment/scripts/`** - Automation Scripts

1. **`deploy.sh`** - Full deployment
   - Applies Terraform
   - Updates kubeconfig
   - Syncs Helm charts
   - Configures ArgoCD
   - Connects GitHub
   - Verifies certificates

2. **`terraform-apply.sh`** - Infrastructure only
   - Initializes Terraform
   - Applies configuration

3. **`apply-argocd-app.sh`** - ArgoCD application deployment

4. **`connect-github-repo.sh`** - Connect GitHub repository to ArgoCD

5. **`get-argocd-password.sh`** - Get ArgoCD login password

6. **`post-deploy-verify.sh`** - Verify deployment status

7. **`destroy.sh`** - Delete all infrastructure

8. **`terraform-destroy.sh`** - Delete Terraform resources

---

#### 📄 **`helmfile.yaml`** - Helm Charts Orchestration

Deploys multiple components in correct order:
1. **NGINX Ingress** (1.2.0) - traffic routing
2. **Cert-Manager** (1.18.2) - certificate management
3. **ExternalDNS** (1.18.0) - DNS automation
4. **ArgoCD** (9.0.5) - GitOps CD
5. **Prometheus** (27.44.1) - metrics monitoring
6. **Grafana** (10.1.4) - visualization

---

### 3. **`src/`** - Application Source

#### 📄 **`Dockerfile`** - Containerization

```dockerfile
Stage 1: Alpine builder
  - Application file preparation

Stage 2: Production image (nginx:alpine)
  - Base image: tomcat:11-jdk21-temurin-alpine (lightweight)
  - Initiate TOMCAT/CATALINA params
  - Configures USER xml 
  - Runs as nginx user (non-root)
  - COPY war
  - EXPOSE 8080 
```

**Image published to AWS ECR:** `773913840750.dkr.ecr.eu-west-2.amazonaws.com/apps/tomcat-app:latest`

---

#### 📄 **`index.html`** - Main Page

```html


```

---

---

#### 📂 **`style/`** - CSS Styles

- `main.scss` - Main style (SCSS)
- `main.css` - Compiled CSS
- `helpers.scss` - Helper styles
- `fonts/clear-sans.css` - Custom fonts

---

#### 📄 **`Rakefile`** - Build Script

For local development and project building

---

### 4. **`.github/workflows/`** - CI/CD Pipelines

Automation via GitHub Actions:

1. **Terraform Deploy Pipeline**
   - Triggers on push/PR to main
   - Checks Terraform syntax (terraform validate)
   - Runs security scanning (Checkov)
   - Applies infrastructure

2. **Docker Build Pipeline**
   - Builds Docker image
   - Scans for CVE (Trivy)
   - Pushes to AWS ECR
   - Uses GitHub Actions OIDC for authentication

3. **Deploy Pipeline**
   - Deploys application to K8s
   - Syncs ArgoCD

---

## 🏗️ Architecture (High-Level)

```
┌─────────────────────────────────────────────────────────────┐
│                        AWS Account (eu-west-2)              │
├─────────────────────────────────────────────────────────────┤
│                                                               │
│  ┌────────────────────────────────────────────────────────┐ │
│  │              VPC (10.0.0.0/16)                          │ │
│  │  ┌──────────────────────────────────────────────────┐  │ │
│  │  │     3x Public Subnets (AZ a, b, c)               │  │ │
│  │  │  - ALB/NLB for NGINX                             │  │ │
│  │  │  - NAT Gateways                                  │  │ │
│  │  └──────────────────────────────────────────────────┘  │ │
│  │                          ↓                              │ │
│  │  ┌──────────────────────────────────────────────────┐  │ │
│  │  │   3x Private Subnets (AZ a, b, c)                │  │ │
│  │  │  - EKS Managed Nodes                             │  │ │
│  │  │  - tomcat-app Pods                                │  │ │
│  │  │  - System Pods                                   │  │ │
│  │  └──────────────────────────────────────────────────┘  │ │
│  └────────────────────────────────────────────────────────┘ │
│                                                               │
├─────────────────────────────────────────────────────────────┤
│ EKS Cluster (Kubernetes 1.34)                               │
├─────────────────────────────────────────────────────────────┤
│                                                               │
│  ┌─────────────────────────────────────────────────────┐   │
│  │ Namespaces & Components:                            │   │
│  │                                                     │   │
│  │ [nginx-ingress] ← NGINX Ingress Controller          │   │
│  │ [cert-manager] ← SSL/TLS certificates               │   │
│  │ [external-dns] ← DNS automation                     │   │
│  │ [argo-cd] ← ArgoCD (GitOps)                         │   │
│  │ [prometheus] ← Metrics monitoring                   │   │
│  │ [grafana] ← Visualization                           │   │
│  │ [default] ← tomcat-app Pod                           │   │
│  │                                                     │   │
│  └─────────────────────────────────────────────────────┘   │
│                                                               │
├─────────────────────────────────────────────────────────────┤
│ Additional AWS services:                                    │
├─────────────────────────────────────────────────────────────┤
│                                                               │
│ • S3 Backend: eks-tfstate-tomcat (Terraform state)        │
│ • DynamoDB: eks-tfstate-tomcat-lock (State locking)       │
│ • ECR: 773913840750.dkr.ecr.eu-west-2.amazonaws.com       │
│        /apps/tomcat-app:latest                              │
│ • Route53: DNS zone (eks.mysite.com)                     │
│ • IAM OIDC: GitHub Actions itetegration                      │
│ • CloudWatch: Logging                                       │
│                                                               │
└─────────────────────────────────────────────────────────────┘
```

---

## 🔄 Workflow (Workflow)

### 1️⃣ Initialization (Bootstrap)
```bash
cd bootstrap
terraform init
terraform apply  # Creates S3 + DynamoDB
```

### 2️⃣ Deploy Infrastructure (IaC)
```bash
cd deployment/terraform
terraform init -reconfigure  # Uses backend from bootstrap
terraform apply  # Creates VPC + EKS + IAM roles
```

### 3️⃣ Deploy Platform (Kubernetes)
```bash
cd deployment
helmfile sync  # Deploys all Helm charts
./scripts/apply-argocd-app.sh  # Connects ArgoCD
```

### 4️⃣ GitOps (Automatic Deployment)
```
GitHub repo push
    ↓
GitHub Actions CI/CD
    ├─ Terraform validate + Checkov
    ├─ Docker build + Trivy scan + ECR push
    └─ ArgoCD sync
       ↓
Kubernetes updates application
```

---

## 🔐 Security

✅ **Infrastructure Security:**
- S3 bucket with encryption (AES256)
- State locking via DynamoDB
- VPC endpoints for private AWS service access
- Non-root user in containers

✅ **CI/CD Security:**
- Trivy: Docker image scanning for CVE
- Checkov: Terraform security best practices
- GitHub Actions OIDC: no AWS keys in secrets
- Pod Identity: instead of IAM keys in environment

✅ **Application Security:**
- HTTPS via Let's Encrypt + Cert-Manager
- DNS validation for certificates
- NGINX on alpine (minimal dependencies)
- Multi-stage Docker build (smaller image size)

---

## 📊 Monitoring

- **Prometheus:** collects metrics (CPU, Memory, Pod count, etc.)
- **Grafana:** visualizes metrics in interactive dashboards
- **CloudWatch:** logging from EKS cluster

---

## 🚀 Main Technologies

| Component | Version | Purpose |
|-----------|---------|---------|
| **Kubernetes (EKS)** | 1.34 | Container orchestration |
| **Terraform** | ≥1.10 | Infrastructure as Code |
| **Helm** | 3.x | Kubernetes package manager |
| **ArgoCD** | 9.0.5 | GitOps continuous deployment |
| **Cert-Manager** | 1.18.2 | SSL/TLS automation |
| **ExternalDNS** | 1.18.0 | DNS automation |
| **NGINX Ingress** | 1.2.0 | Routing and load balancing |
| **Prometheus** | 27.44.1 | Monitoring |
| **Grafana** | 10.1.4 | Metrics visualization |
| **Docker** | latest | Containerization |
| **Trivy** | latest | CVE scanning |
| **Checkov** | latest | IaC security scanning |

---

## 📝 Team Operations

```bash
# Full deployment
cd deployment
./scripts/deploy.sh

# Delete all resources
cd deployment
./scripts/destroy.sh

# Get ArgoCD password
cd deployment
./scripts/get-argocd-password.sh

# Check status
kubectl get all --all-namespaces
```

---

## 🎓 Learning Goals

Project demonstrates:
1. ✅ **Infrastructure as Code** (Terraform + modules)
2. ✅ **Container Orchestration** (Kubernetes/EKS)
3. ✅ **High Availability** (3 AZ, multi-process scaling)
4. ✅ **Security Best Practices** (Pod Identity, RBAC, non-root)
5. ✅ **CI/CD Pipelines** (GitHub Actions + Trivy + Checkov)
6. ✅ **GitOps** (ArgoCD)
7. ✅ **DNS & SSL Automation** (ExternalDNS + Cert-Manager)
8. ✅ **Monitoring** (Prometheus + Grafana)
9. ✅ **Disaster Recovery** (S3 versioning, state locking)
10. ✅ **Production-Grade Architecture** (networking, scalability, cost optimization)

---

## 📌 Important Endpoints

| Service | URL | Protocol |
|---------|-----|----------|
| tomcat-app | `https://eks.mysite.com` | HTTPS |
| ArgoCD UI | `https://argocd.eks.tmysite.com` | HTTPS |
| Prometheus | `http://prometheus.default.svc:9090` | HTTP (within K8s) |
| Grafana | `http://grafana.default.svc:3000` | HTTP (within K8s) |

---

## 📌 Summary

This is a **production-ready** project that demonstrates:
- How to deploy applications on **AWS** using **Kubernetes**
- How to automate infrastructure with **Terraform**
- How to implement **GitOps** practices with **ArgoCD**
- How to configure **monitoring** and **security**
- How to organize **CI/CD** pipelines with security checks

The project is ready for production use and can be adapted for any application
