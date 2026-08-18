#!/bin/bash
# Full setup: Ollama + Llama model + k8sgpt-operator + CR + CronJob
set -e

NAMESPACE=k8sgpt
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BASE_DIR="$SCRIPT_DIR/../base"

echo "==> Running base install (operator + CronJob)"
bash "$BASE_DIR/install.sh"

echo "==> Deploying Ollama"
kubectl apply -f "$SCRIPT_DIR/ollama.yaml"
kubectl rollout status deployment/ollama -n $NAMESPACE --timeout=120s

echo "==> Pulling llama3.2:1b model into Ollama"
kubectl exec -n $NAMESPACE deploy/ollama -- ollama pull llama3.2:1b

echo "==> Applying K8sGPT CR (localai backend, 1h interval)"
kubectl apply -f "$SCRIPT_DIR/k8sgpt-cr.yaml"

echo ""
echo "Done! Ollama + K8sGPT running with hourly refresh."
echo "  kubectl get results -n k8sgpt"
echo "  kubectl get k8sgpts -n k8sgpt"
