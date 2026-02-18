#!/usr/bin/env bash
#
# deploy.sh — Deploy DevOps API to Minikube
#
# This script automates the deployment process:
# 1. Starts minikube if not running
# 2. Builds Docker image in minikube's Docker daemon
# 3. Applies Kubernetes manifests
# 4. Waits for deployment to be ready
# 5. Shows access URL
#

set -euo pipefail

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

log() {
  echo -e "${GREEN}[$(date '+%H:%M:%S')]${NC} $*"
}

warn() {
  echo -e "${YELLOW}[$(date '+%H:%M:%S')]${NC} $*"
}

error() {
  echo -e "${RED}[$(date '+%H:%M:%S')]${NC} $*" >&2
}

# ── Check prerequisites ───────────────────────────────────────────────────────

check_prerequisites() {
  log "Checking prerequisites..."
  
  if ! command -v minikube &> /dev/null; then
    error "minikube not found. Install from https://minikube.sigs.k8s.io/"
    exit 1
  fi
  
  if ! command -v kubectl &> /dev/null; then
    error "kubectl not found. Install from https://kubernetes.io/docs/tasks/tools/"
    exit 1
  fi
  
  log "✓ Prerequisites satisfied"
}

# ── Start minikube ────────────────────────────────────────────────────────────

start_minikube() {
  if minikube status &> /dev/null; then
    log "Minikube already running"
  else
    log "Starting minikube..."
    minikube start --cpus=2 --memory=4096
  fi
  
  # Enable metrics server for HPA
  log "Enabling metrics-server..."
  minikube addons enable metrics-server
}

# ── Build Docker image ────────────────────────────────────────────────────────

build_image() {
  log "Building Docker image in minikube environment..."
  
  # Point Docker CLI to minikube's Docker daemon
  eval $(minikube docker-env)
  
  # Build from parent directory (assumes script is run from k8s-deployment-lab/)
  if [[ -d "../devops-api" ]]; then
    cd ../devops-api
    docker build -t devops-api:latest .
    cd - > /dev/null
    log "✓ Image built successfully"
  else
    error "devops-api directory not found. Expected structure:"
    error "  parent-dir/"
    error "    ├── devops-api/          (FastAPI project)"
    error "    └── k8s-deployment-lab/  (this repo)"
    exit 1
  fi
}

# ── Deploy to Kubernetes ──────────────────────────────────────────────────────

deploy_k8s() {
  log "Deploying to Kubernetes..."
  
  # Apply manifests
  kubectl apply -k manifests/
  
  log "✓ Manifests applied"
}

# ── Wait for deployment ───────────────────────────────────────────────────────

wait_for_deployment() {
  log "Waiting for deployment to be ready..."
  
  kubectl wait --for=condition=available --timeout=120s \
    deployment/devops-api -n devops
  
  log "✓ Deployment ready"
}

# ── Show status ───────────────────────────────────────────────────────────────

show_status() {
  log "Deployment status:"
  echo ""
  
  kubectl get all -n devops
  
  echo ""
  log "ConfigMap:"
  kubectl get configmap -n devops
  
  echo ""
  log "HPA status:"
  kubectl get hpa -n devops
  
  echo ""
  log "Access URL:"
  
  # Get minikube IP and NodePort
  local minikube_ip
  minikube_ip=$(minikube ip)
  
  echo ""
  echo "  API:  http://${minikube_ip}:30080"
  echo "  Docs: http://${minikube_ip}:30080/docs"
  echo ""
  
  warn "To access from browser, use the URLs above"
  warn "Or run: minikube service devops-api -n devops"
}

# ── Main ──────────────────────────────────────────────────────────────────────

main() {
  log "Starting deployment process..."
  
  check_prerequisites
  start_minikube
  build_image
  deploy_k8s
  wait_for_deployment
  show_status
  
  log "Deployment complete!"
}

main
