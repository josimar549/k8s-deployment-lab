# ☸️ Kubernetes Deployment Lab

![Kubernetes](https://img.shields.io/badge/kubernetes-1.28-blue)
![Minikube](https://img.shields.io/badge/minikube-ready-green)

Deploy the DevOps REST API to a local Kubernetes cluster. Demonstrates real K8s operational patterns: Deployments, Services, ConfigMaps, HPA, health checks, resource limits, and troubleshooting workflows.

---

## What This Demonstrates

- **Kubernetes fundamentals** — Pods, Deployments, Services, ConfigMaps, Namespaces
- **High availability** — Multi-replica deployment with health checks
- **Auto-scaling** — Horizontal Pod Autoscaler (HPA) based on CPU/memory
- **Resource management** — Requests and limits for CPU and memory
- **Operational troubleshooting** — `kubectl` commands for debugging live clusters
- **Production patterns** — Rolling updates, readiness/liveness probes, security contexts

---

## Prerequisites

### Install minikube
```bash
# macOS
brew install minikube

# Or download from:
# https://minikube.sigs.k8s.io/docs/start/
```

### Install kubectl
```bash
# macOS
brew install kubectl

# Or download from:
# https://kubernetes.io/docs/tasks/tools/
```

### Verify installation
```bash
minikube version
kubectl version --client
```

---

## Project Structure

```
k8s-deployment-lab/
├── manifests/
│   ├── namespace.yaml       # Isolate resources in 'devops' namespace
│   ├── configmap.yaml       # Application configuration
│   ├── deployment.yaml      # Pod template + replica management
│   ├── service.yaml         # Expose API via NodePort
│   ├── hpa.yaml             # Horizontal Pod Autoscaler
│   └── kustomization.yaml   # Kustomize manifest aggregator
├── deploy.sh                # Automated deployment script
├── troubleshoot.sh          # Debugging commands
└── README.md
```

---

## Quick Start

### Step 1: Start minikube
```bash
minikube start --cpus=2 --memory=4096
minikube addons enable metrics-server  # Required for HPA
```

### Step 2: Build the Docker image
The API must be built in minikube's Docker environment:

```bash
# Point Docker CLI to minikube
eval $(minikube docker-env)

# Build from the devops-api directory
cd ../devops-api
docker build -t devops-api:latest .
cd ../k8s-deployment-lab
```

### Step 3: Deploy
```bash
./deploy.sh
```

This script:
1. Checks prerequisites
2. Starts minikube if needed
3. Builds the Docker image
4. Applies all manifests
5. Waits for deployment to be ready
6. Shows access URL

### Step 4: Access the API
```bash
# Get the URL
minikube service devops-api -n devops --url

# Or manually:
curl http://$(minikube ip):30080/health
```

Open in browser:
```
http://<minikube-ip>:30080/docs
```

---

## Manual Deployment (step-by-step)

If you want to learn the individual commands:

```bash
# 1. Build image in minikube
eval $(minikube docker-env)
cd ../devops-api && docker build -t devops-api:latest . && cd -

# 2. Apply manifests
kubectl apply -k manifests/

# 3. Watch deployment
kubectl get pods -n devops -w

# 4. Check status
kubectl get all -n devops

# 5. Access service
minikube service devops-api -n devops
```

---

## Troubleshooting

Use the included troubleshooting script for common operations:

```bash
# Show all resources
./troubleshoot.sh status

# View pod details and resource usage
./troubleshoot.sh pods

# Stream logs from all pods
./troubleshoot.sh logs

# Describe deployment (useful for debugging)
./troubleshoot.sh describe

# View recent events
./troubleshoot.sh events

# Shell into a running pod
./troubleshoot.sh exec

# Restart the deployment
./troubleshoot.sh restart

# Scale to 3 replicas
./troubleshoot.sh scale 3

# View resource metrics
./troubleshoot.sh metrics

# Check HPA status
./troubleshoot.sh hpa

# Delete all resources
./troubleshoot.sh delete
```

### Common kubectl Commands

```bash
# Get all resources in namespace
kubectl get all -n devops

# Describe a pod
kubectl describe pod <pod-name> -n devops

# View logs
kubectl logs <pod-name> -n devops
kubectl logs -f <pod-name> -n devops  # Follow logs

# Exec into pod
kubectl exec -it <pod-name> -n devops -- /bin/sh

# Port forward (alternative to NodePort)
kubectl port-forward svc/devops-api 8000:8000 -n devops

# Watch pods
kubectl get pods -n devops -w

# Check HPA
kubectl get hpa -n devops

# View ConfigMap
kubectl get configmap devops-api-config -n devops -o yaml

# Restart deployment (rolling restart)
kubectl rollout restart deployment/devops-api -n devops

# Check rollout status
kubectl rollout status deployment/devops-api -n devops

# Scale manually (overrides HPA)
kubectl scale deployment/devops-api -n devops --replicas=3

# Delete everything
kubectl delete -k manifests/
```

---

## Testing Auto-Scaling

The HPA will scale pods based on CPU and memory usage. To test:

### Generate load
```bash
# Get service URL
URL=$(minikube service devops-api -n devops --url)

# Generate CPU load with concurrent requests
for i in {1..1000}; do
  curl -s $URL/metrics > /dev/null &
done

# Watch HPA scale up
kubectl get hpa -n devops -w
```

### Observe scaling
```bash
# Watch pods being created
kubectl get pods -n devops -w

# Check HPA status
kubectl describe hpa devops-api-hpa -n devops
```

The HPA will:
- Scale up when CPU > 70% or memory > 80%
- Scale down after 5 minutes of low usage
- Keep between 2-5 replicas

---

## Key Kubernetes Concepts Demonstrated

### 1. Deployment
- Manages replica sets and pod templates
- Enables rolling updates (zero-downtime deployments)
- Automatic pod rescheduling if nodes fail

### 2. Service
- Stable endpoint for accessing pods
- Load balances traffic across replicas
- NodePort exposes on static port (30080)

### 3. ConfigMap
- Decouples configuration from container image
- Can be updated without rebuilding image
- Injected as environment variables

### 4. HPA
- Automatically scales replicas based on metrics
- Requires metrics-server addon
- Prevents over/under-provisioning

### 5. Probes
- **Liveness**: Restart unhealthy pods
- **Readiness**: Don't send traffic until ready
- **Startup**: Give slow apps time to start

### 6. Resource Limits
- **Requests**: Guaranteed resources for scheduling
- **Limits**: Maximum resources pod can use
- Required for HPA to function

---

## Production Considerations

This lab uses simplified settings. In production, you'd also configure:

- **Ingress** — HTTP(S) routing instead of NodePort
- **TLS** — HTTPS with cert-manager
- **Secrets** — Encrypted storage for sensitive data
- **NetworkPolicies** — Restrict pod-to-pod communication
- **PersistentVolumes** — Stateful storage
- **RBAC** — Role-based access control
- **Monitoring** — Prometheus + Grafana
- **Logging** — ELK or Loki stack
- **Service Mesh** — Istio or Linkerd for advanced traffic management

---

## Cleanup

```bash
# Delete all resources
kubectl delete -k manifests/

# Stop minikube
minikube stop

# Delete minikube cluster (removes all data)
minikube delete
```

---

## What I Learned / Demonstrated

- Writing production-ready Kubernetes manifests (YAML)
- Deploying multi-replica applications with high availability
- Configuring health checks (liveness, readiness, startup probes)
- Setting resource requests and limits for proper scheduling
- Implementing horizontal auto-scaling based on metrics
- Using ConfigMaps for environment-specific configuration
- Troubleshooting live clusters with `kubectl` commands
- Understanding K8s primitives: Pods, Deployments, Services, Namespaces
- Operational patterns: rolling updates, scaling, log inspection, debugging

---

## Next Steps

- **Deploy to cloud** — AWS EKS, GKE, or AKS
- **Add Ingress** — Route traffic with nginx-ingress
- **Add monitoring** — Prometheus + Grafana
- **CI/CD integration** — Auto-deploy from GitHub Actions
- **Helm chart** — Package as reusable Helm chart

---

## Author

**Josimar Arias** — Software Engineer · Mesa, AZ  
[josimar85209@gmail.com](mailto:josimar85209@gmail.com) · [GitHub](https://github.com/josimar549) · [Portfolio](https://josimar549.github.io)

---

## License

MIT
