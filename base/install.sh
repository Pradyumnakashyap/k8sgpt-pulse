#!/bin/bash
# Installs k8sgpt-operator and the hourly refresh CronJob
# Run this first, then set up your AI backend (ollama/azure/bedrock)
set -e

NAMESPACE=k8sgpt
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "==> Creating namespace"
kubectl create namespace $NAMESPACE --dry-run=client -o yaml | kubectl apply -f -

echo "==> Installing k8sgpt-operator via Helm"
helm repo add k8sgpt https://charts.k8sgpt.ai/ --force-update
helm upgrade --install k8sgpt-operator k8sgpt/k8sgpt-operator \
  --namespace $NAMESPACE \
  --wait

echo "==> Applying RBAC"
kubectl apply -f "$SCRIPT_DIR/rbac.yaml"

echo "==> Applying hourly CronJob"
kubectl apply -f "$SCRIPT_DIR/cronjob.yaml"

echo ""
echo "Base install complete. Now set up your AI backend:"
echo "  Ollama:  cd ../ollama && ./install.sh"
echo "  Azure:   cd ../azure && ./setup.sh <api-key> <endpoint> <deployment>"
echo "  Bedrock: cd ../bedrock && ./setup.sh <region> <model-id>"
