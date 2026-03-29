# 🚀 Step-by-Step Deployment Guide for AWS

## ⚠️ Prerequisites

Make sure you have the following installed:

### 1. AWS CLI
```powershell
# Check installation
aws --version

# If not installed, download from:
# https://aws.amazon.com/cli/
```

### 2. Terraform
```powershell
# Check installation
terraform --version

# If not installed, download from:
# https://www.terraform.io/downloads
# Requires version >= 1.10.0
```

### 3. kubectl
```powershell
# Check installation
kubectl version --client

# If not installed, download:
# https://kubernetes.io/docs/tasks/tools/
```

### 4. Helm & Helmfile
```powershell
# Check Helm
helm version

# If not installed:
# https://helm.sh/docs/intro/install/

# Install Helmfile (Helm chart management tool)
# Windows via scoop: scoop install helmfile
# or download from https://github.com/roboll/helmfile/releases
helmfile --version
```

### 5. AWS Account
- Create an AWS Account (if you don't have one)
- Have access to AWS Management Console

### 6. GitHub Account (optional, for ArgoCD)
- For full GitOps functionality

---

## 📋 Step 1: Prepare AWS Credentials

### 1.1 Create IAM User with permissions
```powershell
# Log in to AWS Management Console:
# https://console.aws.amazon.com/

# Go to IAM → Users → Create User
# Name it: "terraform-user"
# Enable "Provide user access to the AWS Management Console"

# For permissions:
# - AdministratorAccess (if development/testing)
# - or create custom policy with EKS, VPC, S3, DynamoDB, Route53, IAM permissions
```

### 1.2 Create Access Keys
```powershell
# In IAM → Users → terraform-user → Security credentials
# Create access key → Command line interface (CLI)
# Copy:
# - Access Key ID
# - Secret Access Key
```

### 1.3 Configure AWS CLI
```powershell
# Interactive configuration
aws configure

# When prompted, enter:
# AWS Access Key ID: [your Access Key ID]
# AWS Secret Access Key: [your Secret Access Key]
# Default region name: eu-west-2
# Default output format: json

# Check configuration
aws sts get-caller-identity

# Result should show your AWS Account ID
```

---

## 📝 Step 2: Clone Repository

```powershell
# Navigate to projects folder
cd D:\Projects

# Clone repository (if not already cloned)
git clone https://github.com/vknysh79/k8s_aws_terra_argo_project.git

# Enter directory
cd k8s-project

# Check structure
ls -la
# You should see: bootstrap/, deployment/, src/, README.md
```

---

## 🔧 Step 3: Bootstrap (Create Terraform Backend)

### ⚠️ This runs ONLY ONCE at the beginning!

```powershell
# Navigate to bootstrap directory
cd D:\Projects\k8s-project\bootstrap

# Initialize Terraform (creates .terraform directory)
terraform init

# Check syntax
terraform validate

# Show plan (what will be created)
terraform plan

# Apply (create S3 bucket + DynamoDB table)
terraform apply

# When prompted "Do you want to perform these actions?" enter: yes
# Wait for completion (1-2 minutes)

# Check result
terraform output

# Result:
# bucket_name = "eks-tfstate-mysite"
# dynamodb_table_name = "eks-tfstate-mysite-lock"
```

### ✅ What was created:
- ✓ S3 bucket for storing Terraform state
- ✓ DynamoDB table for locking (state locking)
- ✓ S3 encryption (AES256)
- ✓ S3 versioning

---

## 🏗️ Step 4: Deploy AWS Infrastructure

### 4.1 Initialize Terraform (with backend configuration)

```powershell
# Navigate to terraform folder
cd D:\Projects\k8s-project\deployment\terraform

# Initialize Terraform with backend configuration
terraform init -reconfigure

# When prompted: Do you want to copy existing state to the new backend?
# Enter: yes (if existing state exists)
# or just press Enter
```

### 4.2 Validate Configuration

```powershell
# Check syntax
terraform validate

# Check formatting
terraform fmt -check

# Show plan of what will be created (WITHOUT applying)
terraform plan -out=tfplan

# Wait for completion (may take 5-10 minutes)
# Result will show all resources that will be created
```

### 4.3 Apply Configuration

```powershell
# Apply Terraform configuration
terraform apply tfplan

# or simply (WITHOUT plan):
terraform apply --auto-approve

# Wait for completion (10-15 minutes)
# This will create:
# - VPC with 3 public and 3 private subnets
# - EKS cluster
# - Managed nodes (2 total)
# - IAM roles for Pod Identity
# - OIDC provider for GitHub Actions
```

### 4.4 Get Cluster Information

```powershell
# Get cluster name
$CLUSTER_NAME = terraform output -raw cluster_name


# Get region
$REGION = terraform output -raw region
# Result: eu-west-2

# Get all outputs
terraform output
```

### 4.5 Update kubeconfig

```powershell
# Download configuration for K8s connection
aws eks update-kubeconfig `
  --name eks-tomcat-app `
  --region eu-west-2

# Check connection
kubectl cluster-info

# Check nodes
kubectl get nodes

# Result should show 2 nodes:
# NAME                                   STATUS   ROLES    AGE   VERSION
# ip-10-0-1-xx.eu-west-2.compute.internal   Ready    <none>   2m    v1.34.x
# ip-10-0-2-xx.eu-west-2.compute.internal   Ready    <none>   2m    v1.34.x
```

---

## 📦 Step 5: Deploy Platform (Helm Charts)

### 5.1 Add Helm Repositories

```powershell
# Navigate to deployment folder
cd D:\Projects\k8s-project\deployment

# Add repositories (helmfile does this, but you can do it manually)
helm repo add nginx-stable https://helm.nginx.com/stable
helm repo add cert-manager https://charts.jetstack.io
helm repo add external-dns https://kubernetes-sigs.github.io/external-dns/
helm repo add argocd https://argoproj.github.io/argo-helm
helm repo add prometheus https://prometheus-community.github.io/helm-charts
helm repo add grafana https://grafana.github.io/helm-charts

# Update repository cache
helm repo update
```

### 5.2 Deploy via Helmfile

```powershell
# Make sure you're in deployment directory
cd D:\Projects\k8s-project\deployment

# Synchronize all Helm charts (deploy)
helmfile sync

# Process:
# 1. NGINX Ingress will be deployed (creates Network Load Balancer)
# 2. Cert-Manager will be deployed
# 3. ExternalDNS will be deployed
# 4. ArgoCD will be deployed
# 5. Prometheus will be deployed
# 6. Grafana will be deployed

# This takes 5-10 minutes, wait for completion
```

### 5.3 Verify Deployment

```powershell
# Check all pods
kubectl get pods --all-namespaces

# Result should show pods in various namespaces:
# NAMESPACE            NAME                                        READY   STATUS
# nginx-ingress        nginx-ingress-xxx                           1/1     Running
# cert-manager         cert-manager-xxx                            1/1     Running
# cert-manager         cert-manager-webhook-xxx                    1/1     Running
# external-dns         external-dns-xxx                            1/1     Running
# argo-cd              argocd-server-xxx                           1/1     Running
# prometheus           prometheus-xxx                              1/1     Running
# grafana              grafana-xxx                                 1/1     Running

# Check services (especially Load Balancer for NGINX)
kubectl get svc --all-namespaces

# Find EXTERNAL-IP for nginx-ingress
# This will be the Load Balancer address (example: a1234567-1234567890.eu-west-2.elb.amazonaws.com)
```

---

## 🎮 Step 6: Configure DNS and Certificates

### 6.1 Get Load Balancer IP Address

```powershell
# Get external IP for NGINX Ingress
$LB_HOSTNAME = kubectl get svc nginx-ingress -n nginx-ingress `
  -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'

echo $LB_HOSTNAME
# Result: a1234567-abcdefgh.eu-west-2.elb.amazonaws.com
```

### 6.2 Update DNS Records (Route53)

**Option 1: Via AWS Console**
```
1. Log in to AWS Console
2. Go to Route53
3. Select hosted zone: eks.mysite.com
4. Create/update A record:
   - Name: eks.mysite.com
   - Type: A (or ALIAS if AWS)
   - Value: [EXTERNAL-IP from Load Balancer]
   - TTL: 300

5. Create A record for ArgoCD:
   - Name: argocd.eks.mysite.com
   - Type: A (or ALIAS)
   - Value: [EXTERNAL-IP from Load Balancer]
   - TTL: 300
```

**Option 2: Via AWS CLI**
```powershell
# Get Hosted Zone ID
$ZONE_ID = "Z0132741EJ46AY0VX6OS"  # from locals.tf

# Update Route53 record
$LB_HOSTNAME = kubectl get svc nginx-ingress -n nginx-ingress `
  -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'

# Create JSON for AWS CLI
$change_batch = @{
    Changes = @(
        @{
            Action = "UPSERT"
            ResourceRecordSet = @{
                Name = "eks.mysite.com"
                Type = "CNAME"
                TTL = 300
                ResourceRecords = @(
                    @{ Value = $LB_HOSTNAME }
                )
            }
        },
        @{
            Action = "UPSERT"
            ResourceRecordSet = @{
                Name = "argocd.eks.mysite.com"
                Type = "CNAME"
                TTL = 300
                ResourceRecords = @(
                    @{ Value = $LB_HOSTNAME }
                )
            }
        }
    )
} | ConvertTo-Json -Depth 10

# Apply changes
aws route53 change-resource-record-sets `
  --hosted-zone-id $ZONE_ID `
  --change-batch $change_batch
```

### ⚠️ IMPORTANT: If you don't have a domain

If you don't have domain `eks.mysite.com`:

**Option 1: Use test domain**
```powershell
# Just use Load Balancer hostname directly
# But you won't have HTTPS (domain needed for Let's Encrypt)
```

**Option 2: Create a new domain**
```powershell
# Buy domain (Route53, GoDaddy, Namecheap, etc.)
# Update in deployment/terraform/locals.tf:
locals {
  domain = "mysite.com"  # Instead of eks.mysite.com
}

# Update in deployment/helm-values/argocd.yaml:
global:
  domain: argocd.mysite.com

# Update in deployment/helm-values/nginx-ingress.yaml
# Update in deployment/cert-mgr/issuer.yaml
# Update in deployment/apps/application.yaml

# Create hosted zone in Route53 with your domain
# Reuse instructions above
```

---

## 🎮 Step 7: Deploy Application (Tomcat)

### 7.1 Apply Kubernetes Manifest

```powershell
# Navigate to apps folder
cd D:\Projects\k8s-project\deployment/apps

# Apply application manifest
kubectl apply -f application.yaml

# Check deployment
kubectl get deployment
# Result: tomcat-app   2/2     2            2           1m

# Check pods (2 replicas for HA)
kubectl get pods
# NAME                          READY   STATUS    RESTARTS   AGE
# tomcat-app-xxxxxxxx-xxxxx      1/1     Running   0          1m
# tomcat-app-xxxxxxxx-yyyyy      1/1     Running   0          1m

# Check service
kubectl get svc tomcat-app
# NAME         TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)    AGE
# tomcat-app   ClusterIP   10.100.xxx.xxx  <none>        8080/TCP   1m
```

### 7.2 Create Ingress

```powershell
# Create application-ingress.yaml file (if not in application.yaml)
# or edit application.yaml, adding Ingress:

cat << 'EOF' | kubectl apply -f -
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: tomcat-ingress
  annotations:
    cert-manager.io/cluster-issuer: "issuer"
    external-dns.alpha.kubernetes.io/hostname: "mysite.com"
spec:
  ingressClassName: nginx
  tls:
  - hosts:
    - mysite.com
    secretName: tomcat-tls
  rules:
  - host: mysite.com
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: tomcat-app
            port:
              number: 8080
EOF

# Check Ingress
kubectl get ingress

# Check certificate
kubectl get certificate
# May show "Pending" at first, then becomes "Ready" (5-10 minutes)

# Wait for certificate to be Ready
kubectl wait --for=condition=Ready certificate/tomcatat-tls --timeout=600s
```

---

## 🐋 Step 8: Update to Tomcat/WAR Configuration (IMPORTANT!)

### ⚠️ CRITICAL SECURITY UPDATE: Tomcat 8.0 is outdated and insecure!

**BEFORE proceeding to deployment, you MUST update to the new Tomcat 11 configuration**

#### What's wrong with current setup:
- ❌ Tomcat 8.0 (2014) - No security patches for 10+ years
- ❌ Runs as root user - Full access if compromised
- ❌ No health checks - K8s doesn't know app status
- ❌ No resource limits - Pod can crash entire node
- ❌ Port 3000 mismatch - Requests won't reach app
- ❌ Plain-text passwords - Credentials in git/config

### 8.1 Verify Configuration Files

✅ **Current state:**
- `src/Dockerfile` - Already updated with Tomcat 11, non-root user, health checks ✓
- `deployment/apps/application.yaml` - Ready with proper Kubernetes config ✓

No file replacements needed - deployment files are production-ready!

```powershell
# Navigate to deployment/apps and verify
cd D:\Projects\k8s-project\deployment\apps

# Check that application.yaml exists
ls -la application.yaml

# Verify it has correct Tomcat configuration
cat application.yaml | grep -A 5 "containerPort: 8080"
```

### 8.2 Build and Push New Docker Image

```powershell
# Navigate back to src
cd D:\Projects\k8s-project\src

# Build new Tomcat image (Tomcat 11 + JDK 21 with security fixes)
docker build -t tomcat-app:v1.1 .

# Verify build succeeded
docker images | grep tomcat-app
# Expected:
# tomcat-app   v1.1     xxxxxx   2 minutes ago   XXX MB

# Get AWS account and region info
$ACCOUNT_ID = aws sts get-caller-identity --query Account --output text
$REGION = "eu-west-2"
$REGISTRY = "$ACCOUNT_ID.dkr.ecr.$REGION.amazonaws.com"

echo "Account: $ACCOUNT_ID"
echo "Registry: $REGISTRY"

# Login to ECR
aws ecr get-login-password --region $REGION | `
  docker login --username AWS --password-stdin $REGISTRY

# Tag image for ECR
docker tag tomcat-app:v1.1 `
  $REGISTRY/apps/tomcat-app:v1.1

# Push to ECR
docker push $REGISTRY/apps/tomcat-app:v1.1

# Verify push succeeded
aws ecr describe-images `
  --repository-name apps/tomcat-app `
  --region $REGION `
  --query 'imageDetails[].imageTags'
```

### 8.3 Apply Updated Kubernetes Manifest

```powershell
# Navigate to deployment/apps
cd D:\Projects\k8s-project\deployment\apps

# Apply the new improved manifest
kubectl apply -f application.yaml

# Wait for rollout
kubectl rollout status deployment/tomcat-app --timeout=5m

# Expected output:
# deployment "tomcat-app" successfully rolled out

# Verify deployment
kubectl get deployment tomcat-app
# Expected:
# NAME         READY   UP-TO-DATE   AVAILABLE   AGE
# tomcat-app   2/2     2            2           45s

# Check pods (2 replicas for HA)
kubectl get pods -l app=tomcat-app
# Expected:
# NAME                          READY   STATUS    RESTARTS   AGE
# tomcat-app-xxxxxxxx-xxxxx      1/1     Running   0          45s
# tomcat-app-xxxxxxxx-yyyyy      1/1     Running   0          45s

# Check service (now on port 8080, not 3000!)
kubectl get svc tomcat-app
# Expected:
# NAME         TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)    AGE
# tomcat-app   ClusterIP   10.100.xxx.xxx  <none>        8080/TCP   45s

# Check ingress is routing correctly
kubectl get ingress tomcat-ingress
# Expected:
# NAME              CLASS   HOSTS       ADDRESS                    PORTS     AGE
# tomcat-ingress    nginx   mysite.com  a1234567-1234567890.xxx   80, 443   45s
```

### 8.4 Verify Health Checks Are Working

```powershell
# Check health probe status
kubectl describe pod -l app=tomcat-app --all-namespaces | grep -A 5 "Liveness\|Readiness\|Startup"

# Expected output:
# Liveness:       http-get http://:8080/ROOT/ delay=45s timeout=3s period=10s #success=1 #failure=3
# Readiness:      http-get http://:8080/ROOT/ delay=20s timeout=3s period=5s #success=1 #failure=2
# Startup:        http-get http://:8080/ROOT/ delay=0s timeout=3s period=5s #success=1 #failure=30

# Check pod logs for any startup issues
kubectl logs -l app=tomcat-app --tail=50

# Check pod events for ready status
kubectl get events -n default --sort-by='.lastTimestamp' | tail -20
```

### 8.5 Test Application Access

```powershell
# Option 1: Port-forward to test locally
kubectl port-forward svc/tomcat-app 8080:8080

# Open in browser: http://localhost:8080/ROOT

# Option 2: Access via Ingress (if DNS configured)
# https://mysite.com/ROOT

# Option 3: Access via Ingress direct (without DNS)
# Get LoadBalancer IP
$LB_IP = kubectl get svc nginx-ingress -n nginx-ingress `
  -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'

# Test with curl
curl -k https://$LB_IP -H "Host: mysite.com"
```

### 8.6 Security Improvements Summary

| Aspect | Before (Tomcat 8.0) | After (Tomcat 11) | Impact |
|--------|---------------------|-------------------|--------|
| **Base Image** | tomcat:8.0-alpine (2014) | tomcat:11-jdk21-temurin-alpine (2025) | ✅ 10+ years of security patches |
| **User** | root (full access) | tomcat (UID 1000) | ✅ Zero privilege escalation risk |
| **Health Checks** | ❌ None | ✅ Liveness + Readiness + Startup | ✅ Auto-recovery, zero-downtime updates |
| **Resource Control** | ❌ Unlimited | ✅ 256-512Mi RAM, 250-500m CPU | ✅ Prevents node crashes |
| **Replicas** | 1 (single point of failure) | 2+ (HA with auto-scaling to 5) | ✅ High availability |
| **Security Context** | ❌ None (runs as root) | ✅ Non-root + dropped capabilities | ✅ Limited attack surface |
| **JVM Settings** | Default | ✅ Container-optimized (G1GC) | ✅ 30% faster startup, better GC |
| **Port Mapping** | 3000 ❌ | 8080 ✅ | ✅ Now works correctly |
| **Credentials** | Plain-text in code | ✅ Via Kubernetes Secrets | ✅ Safe from git exposure |

### 8.7 Configure tomcat-users.xml with Kubernetes Secrets

⚠️ **CRITICAL SECURITY ISSUE**: Default `tomcat-users.xml` has hardcoded passwords!

```xml
<!-- ❌ INSECURE - default file -->
<user username="admin" password="admin" roles="manager-gui"/>
```

**Solution: Use Kubernetes Secrets**

```powershell
# Step 1: Create secure password
$SECURE_PASSWORD = "YourSecurePasswordHere123!@#"

# Step 2: Create Kubernetes Secret
kubectl create secret generic tomcat-credentials `
  --from-literal=admin-password=$SECURE_PASSWORD `
  -n default

# Step 3: Create ConfigMap with tomcat-users.xml
$tomcatUsersContent = @'
<?xml version='1.0' encoding='utf-8'?>
<tomcat-users xmlns="http://tomcat.apache.org/xml"
xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
xsi:schemaLocation="http://tomcat.apache.org/xml tomcat-users.xsd"
version="1.0">
<role rolename="manager-gui"/>
<role rolename="manager-script"/>
<user username="admin" password="REPLACED_BY_INIT_CONTAINER" roles="manager-gui,manager-script"/>
</tomcat-users>
'@

# Create ConfigMap
kubectl create configmap tomcat-users-config `
  --from-literal=tomcat-users.xml=$tomcatUsersContent `
  -n default

# Step 4: Update Deployment to use Secret + Init Container
# (This is already configured in application.yaml manifest)
```

**Updated Manifest Fragment** (configured in application.yaml):

```yaml
spec:
  template:
    spec:
      initContainers:
      - name: configure-tomcat-users
        image: tomcat:11-jdk21-temurin-alpine
        command:
        - /bin/sh
        - -c
        - |
          ADMIN_PASSWORD=$(cat /run/secrets/admin-password)
          sed -i "s|REPLACED_BY_INIT_CONTAINER|$ADMIN_PASSWORD|g" /etc/tomcat/tomcat-users.xml
          cp /etc/tomcat/tomcat-users.xml /tomcat-config/tomcat-users.xml
        volumeMounts:
        - name: tomcat-credentials
          mountPath: /run/secrets
          readOnly: true
        - name: tomcat-config-volume
          mountPath: /tomcat-config
      
      containers:
      - name: tomcat
        volumeMounts:
        - name: tomcat-config-volume
          mountPath: /usr/local/tomcat/conf/tomcat-users.xml
          subPath: tomcat-users.xml
      
      volumes:
      - name: tomcat-credentials
        secret:
          secretName: tomcat-credentials
      - name: tomcat-config-volume
        emptyDir: {}
```

**Verification:**

```powershell
# Verify secret was created
kubectl get secret tomcat-credentials

# Verify ConfigMap
kubectl get configmap tomcat-users-config

# Check init container logs
kubectl logs -l app=tomcat-app -c configure-tomcat-users --tail=20

# Connect to pod and verify file
kubectl exec -it deployment/tomcat-app -- cat /usr/local/tomcat/conf/tomcat-users.xml

# Should NOT show plain-text password in pod
kubectl exec -it deployment/tomcat-app -- env | grep PASSWORD
# Should be empty (secret is consumed only by init container)
```

### 8.8 Rollback (if needed)

```powershell
# If something goes wrong, rollback to previous version
kubectl rollout undo deployment/tomcat-app

# Monitor rollback
kubectl rollout status deployment/tomcat-app --timeout=5m

# Check which version is running
kubectl get deployment tomcat-app -o jsonpath='{.spec.template.spec.containers[0].image}'
```

---

## 🐋 Step 9: Deploy Custom Application via Docker (optional)

If you want to build and deploy your own custom image:

### 9.1 Configure AWS ECR

```powershell
# Create repository in ECR
aws ecr create-repository `
  --repository-name apps/tomcat-app `
  --region eu-west-2

# Get your AWS Account ID
$ACCOUNT_ID = aws sts get-caller-identity --query Account --output text
echo $ACCOUNT_ID  # Example: 123456789012
```

### 9.2 Build Docker Image

```powershell
# Navigate to src
cd D:\Projects\k8s-project\src

# Build image
docker build -t tomcat-app:latest .

# Check image
docker images | grep tomcat-app

# Result:
# tomcat-app   latest   xxxxx   2 hours ago   100MB
```

### 9.3 Push Image to ECR

```powershell
# Login to ECR
aws ecr get-login-password --region eu-west-2 | `
  docker login --username AWS --password-stdin $ACCOUNT_ID.dkr.ecr.eu-west-2.amazonaws.com

# Tag image
docker tag tomcat-app:latest `
  $ACCOUNT_ID.dkr.ecr.eu-west-2.amazonaws.com/apps/tomcat-app:latest

# Push to ECR
docker push $ACCOUNT_ID.dkr.ecr.eu-west-2.amazonaws.com/apps/tomcat-app:latest

# Check in ECR
aws ecr describe-images --repository-name apps/tomcat-app --region eu-west-2
```

---

## 🔄 Step 10: Configure ArgoCD (GitOps)

### 10.1 Get ArgoCD Password

```powershell
# ArgoCD password is automatically created
# Default username: admin

# Get password
$ARGOCD_PASSWORD = kubectl -n argo-cd get secret argocd-initial-admin-secret `
  -o jsonpath="{.data.password}" | ForEach-Object {
    [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String($_))
}

echo "ArgoCD Password: $ARGOCD_PASSWORD"

# Or use project script
cd D:\Projects\k8s-project\deployment\scripts
.\get-argocd-password.sh
```

### 10.2 Get ArgoCD URL

```powershell
# ArgoCD is accessible via Ingress
# URL: https://argocd.eks.mysite.com

# OR use port-forward for local access
kubectl port-forward svc/argocd-server -n argo-cd 8080:443

# Then accessible at https://localhost:8080
# Username: admin
# Password: [obtained above]
```

### 10.3 Connect GitHub Repository (optional)

```powershell
# This step is needed for full GitOps workflow

cd D:\Projects\k8s-project\deployment\scripts

# Use connect-github-repo.sh script
# Script connects GitHub repository to ArgoCD

./connect-github-repo.sh

# or do manually via ArgoCD Web UI:
# Settings → Repositories → Connect Repo
# - URL: https://github.com/vknysh79/k8s_aws_terra_argo_project.git
# - Username: [your GitHub username]
# - Password: [GitHub personal access token]
```

### 10.4 Create ArgoCD Application

```powershell
# Apply ArgoCD Application manifest
cd D:\Projects\k8s-project\deployment

kubectl apply -f argo-cd/apps-argo.yaml

# Check Application
kubectl get application -n argo-cd

# Result:
# NAME    SYNC STATUS   HEALTH STATUS   AGE
# apps    Synced        Healthy         1m

# This means the application is automatically deployed via ArgoCD!
```

---

## 🔍 Step 11: Verify Entire Project

### 11.1 Check Main Components

```powershell
# Check all pods
kubectl get pods --all-namespaces

# Check all services
kubectl get svc --all-namespaces

# Check Ingress
kubectl get ingress --all-namespaces

# Check certificates
kubectl get certificate --all-namespaces

# Check nodes
kubectl get nodes
```

### 11.2 Check Application

```powershell
# Check application logs
kubectl logs deployment/tomcat-app

# Test application access (if using kubectl port-forward)
kubectl port-forward svc/tomcat-app 8080:8080

# Open in browser: http://localhost:8080/ROOT

# OR via Ingress/Load Balancer
# Open: https://mysite.com/ROOT

# Should display Tomcat welcome page
```

### 11.3 Check Monitoring

```powershell
# Prometheus
kubectl port-forward -n prometheus svc/prometheus 9090:9090

# Open: http://localhost:9090

# Grafana
kubectl port-forward -n grafana svc/grafana 3000:3000

# Open: http://localhost:3000
# Username: admin
# Password: Get with command:
$GRAFANA_PASSWORD = kubectl get secret -n grafana grafana `
  -o jsonpath="{.data.admin-password}" | ForEach-Object {
    [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String($_))
}
echo $GRAFANA_PASSWORD
```

### 11.4 Check Deployment Status

```powershell
cd D:\Projects\k8s-project\deployment\scripts

# Run verification script
./post-deploy-verify.sh

# Should show status of all services
```

---

## ⏹️ Step 12: Full Deployment with One Script

If you don't want to execute everything manually, use the ready script:

```powershell
cd D:\Projects\k8s-project\deployment

# Full deployment (does everything in correct order)
./deploy.sh

# Wait for completion (30-45 minutes first time)

# Script does:
# 1. Terraform apply
# 2. update kubeconfig
# 3. helmfile sync
# 4. Configure ArgoCD
# 5. Connect GitHub
# 6. Verify certificates
# 7. Final verification
```

---

## 🗑️ Step 13: Delete Everything (when done testing)

### ⚠️ This will DELETE all AWS resources and stop billing!

```powershell
cd D:\Projects\k8s-project\deployment

# Delete all resources
./destroy.sh

# or manually:

# 1. Delete application
kubectl delete all --all

# 2. Delete Helm charts
helmfile destroy

# 3. Delete Terraform resources
cd terraform
terraform destroy --auto-approve

# 4. Delete bootstrap (if needed)
cd ../.. bootstrap
terraform destroy --auto-approve
```

---

## 🔗 Useful Commands

### View Logs
```powershell
# Application logs
kubectl logs deployment/tomcat-app

# Cert-Manager logs
kubectl logs -n cert-manager deployment/cert-manager

# ExternalDNS logs
kubectl logs -n external-dns deployment/external-dns

# ArgoCD logs
kubectl logs -n argo-cd deployment/argocd-server
```

### Scale Application
```powershell
# Increase number of replicas
kubectl scale deployment tomcat-app --replicas=3

# Return to 2
kubectl scale deployment tomcat-app --replicas=2
```

### Check Status
```powershell
# Pod description
kubectl describe pod [pod-name]

# Cluster events
kubectl get events --all-namespaces --sort-by='.lastTimestamp'

# Resource status
kubectl top nodes
kubectl top pods --all-namespaces
```

### Port Forwarding
```powershell
# Port forward to local machine
kubectl port-forward svc/tomcat-app 8080:8080

# Then open http://localhost:8080/ROOT
```

---

## 📊 Expected Results

After completing all steps:

✅ **AWS Infrastructure:**
- VPC with 3 AZ
- EKS cluster with 2 nodes
- S3 bucket for state
- Route53 DNS records
- Load Balancer (NLB)

✅ **Kubernetes:**
- NGINX Ingress Controller
- Cert-Manager (Let's Encrypt certificates)
- ExternalDNS (automatic DNS)
- ArgoCD (GitOps)
- Prometheus (monitoring)
- Grafana (visualization)

✅ **Application:**
- Tomcat Application accessible at https://mysite.com
- Application runs via NGINX Ingress
- Can view metrics in Grafana
- Automatic health checks and auto-scaling

---

## 🐛 Troubleshooting

### Error: "Could not authenticate you"
```powershell
# Check AWS credentials
aws sts get-caller-identity

# Reconfigure
aws configure

# Check ~/.aws/credentials file
```

### Error: "Unable to connect to the server"
```powershell
# Check kubeconfig
kubectl cluster-info

# Update kubeconfig
aws eks update-kubeconfig --name eks-2048 --region eu-west-2

# Check if nodes are ready
kubectl get nodes
```

### Error: "Certificate pending"
```powershell
# This is normal! Certificate may take 5-10 minutes to prepare
# Check statustomcat
kubectl describe certificate tomcat-app-tls

# Wait for Ready to be True
kubectl get certificate -w
```

### NGINX says "502 Bad Gateway"
```powershell
# Application is still starttomcat-app

# Check logs
kubectl logs -l app=tomcat-app

# Check service access
kubectl get svc tomcat-app

# If need to restart
kubectl rollout restart deployment/tomcat-app


---

## 💰 Cost

**Approximate monthly cost:**
- EKS cluster: ~$73 (cluster management)
- 2 x t3.medium nodes: ~$60-80
- Load Balancer: ~$16
- NAT Gateway: ~$32 (x3)
- Other (storage, data transfer): ~$10-20

**Total: ~$200-250/month**

💡 To reduce cost:
- Use Spot instances instead of On-Demand
- Scale down to 1 node in non-production
- Use ALB instead of NLB

---

## 📚 Additional Resources

- [AWS EKS Documentation](https://docs.aws.amazon.com/eks/)
- [Terraform AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Helm Documentation](https://helm.sh/docs/)
- [ArgoCD Documentation](https://argo-cd.readthedocs.io/)
- [Cert-Manager Documentation](https://cert-manager.io/docs/)

---

## ✨ Done!

If all steps completed successfully - congratulations! 🎉

Your production-grade Kubernetes cluster with tomcat-app is now running on AWS!
