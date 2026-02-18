#!/usr/bin/env bash
#
# troubleshoot.sh — Common Kubernetes troubleshooting commands
#
# Quick reference for debugging the deployment
#

set -euo pipefail

NAMESPACE="devops"

echo "=== Kubernetes Troubleshooting Commands ==="
echo ""

# ── Show help ─────────────────────────────────────────────────────────────────

show_help() {
  cat << EOF
Usage: ./troubleshoot.sh [command]

Commands:
  status      Show all resources
  pods        List pods with details
  logs        Show logs from all pods
  describe    Describe deployment
  events      Show recent events
  exec        Exec into a pod (interactive)
  restart     Restart deployment
  scale       Scale deployment to N replicas
  metrics     Show pod resource usage
  hpa         Show HPA status
  delete      Delete all resources
  
Examples:
  ./troubleshoot.sh status
  ./troubleshoot.sh logs
  ./troubleshoot.sh scale 3
EOF
}

# ── Status ────────────────────────────────────────────────────────────────────

cmd_status() {
  echo "📊 Resource Status (namespace: $NAMESPACE)"
  echo ""
  kubectl get all -n $NAMESPACE
  echo ""
  kubectl get configmap,hpa -n $NAMESPACE
}

# ── Pods ──────────────────────────────────────────────────────────────────────

cmd_pods() {
  echo "🔍 Pod Details"
  echo ""
  kubectl get pods -n $NAMESPACE -o wide
  echo ""
  echo "Pod Resource Usage:"
  kubectl top pods -n $NAMESPACE 2>/dev/null || echo "Metrics not available (wait for metrics-server)"
}

# ── Logs ──────────────────────────────────────────────────────────────────────

cmd_logs() {
  echo "📝 Recent Logs (all pods)"
  echo ""
  
  # Get all pod names
  pods=$(kubectl get pods -n $NAMESPACE -o name)
  
  for pod in $pods; do
    echo "=== Logs from $pod ==="
    kubectl logs -n $NAMESPACE $pod --tail=20
    echo ""
  done
}

# ── Describe ──────────────────────────────────────────────────────────────────

cmd_describe() {
  echo "📋 Deployment Description"
  echo ""
  kubectl describe deployment devops-api -n $NAMESPACE
}

# ── Events ────────────────────────────────────────────────────────────────────

cmd_events() {
  echo "📅 Recent Events"
  echo ""
  kubectl get events -n $NAMESPACE --sort-by='.lastTimestamp' | tail -20
}

# ── Exec ──────────────────────────────────────────────────────────────────────

cmd_exec() {
  echo "💻 Opening shell in pod..."
  
  # Get first running pod
  pod=$(kubectl get pods -n $NAMESPACE -l app=devops-api \
    -o jsonpath='{.items[0].metadata.name}')
  
  if [[ -z "$pod" ]]; then
    echo "❌ No running pods found"
    exit 1
  fi
  
  echo "Connecting to: $pod"
  kubectl exec -it -n $NAMESPACE $pod -- /bin/sh
}

# ── Restart ───────────────────────────────────────────────────────────────────

cmd_restart() {
  echo "🔄 Restarting deployment..."
  kubectl rollout restart deployment/devops-api -n $NAMESPACE
  kubectl rollout status deployment/devops-api -n $NAMESPACE
}

# ── Scale ─────────────────────────────────────────────────────────────────────

cmd_scale() {
  local replicas="${1:-2}"
  echo "⚖️  Scaling to $replicas replicas..."
  kubectl scale deployment/devops-api -n $NAMESPACE --replicas=$replicas
  kubectl get pods -n $NAMESPACE -w
}

# ── Metrics ───────────────────────────────────────────────────────────────────

cmd_metrics() {
  echo "📈 Resource Metrics"
  echo ""
  echo "Node metrics:"
  kubectl top nodes
  echo ""
  echo "Pod metrics:"
  kubectl top pods -n $NAMESPACE
}

# ── HPA ───────────────────────────────────────────────────────────────────────

cmd_hpa() {
  echo "🎯 Horizontal Pod Autoscaler Status"
  echo ""
  kubectl get hpa -n $NAMESPACE
  echo ""
  kubectl describe hpa devops-api-hpa -n $NAMESPACE
}

# ── Delete ────────────────────────────────────────────────────────────────────

cmd_delete() {
  echo "🗑️  Deleting all resources..."
  read -p "Are you sure? (yes/no): " confirm
  
  if [[ "$confirm" == "yes" ]]; then
    kubectl delete -k manifests/
    echo "✓ Resources deleted"
  else
    echo "Cancelled"
  fi
}

# ── Main ──────────────────────────────────────────────────────────────────────

main() {
  local command="${1:-status}"
  
  case "$command" in
    status)    cmd_status ;;
    pods)      cmd_pods ;;
    logs)      cmd_logs ;;
    describe)  cmd_describe ;;
    events)    cmd_events ;;
    exec)      cmd_exec ;;
    restart)   cmd_restart ;;
    scale)     cmd_scale "${2:-2}" ;;
    metrics)   cmd_metrics ;;
    hpa)       cmd_hpa ;;
    delete)    cmd_delete ;;
    help|--help|-h) show_help ;;
    *)
      echo "Unknown command: $command"
      echo ""
      show_help
      exit 1
      ;;
  esac
}

main "$@"
