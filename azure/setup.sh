#!/bin/bash
# Sets up K8sGPT with Azure OpenAI backend
# Usage: ./setup.sh <api-key> <azure-endpoint> <deployment-name>
#
# Example:
#   ./setup.sh sk-xxx https://my-resource.cognitiveservices.azure.com/ gpt-4-1-mini
set -e

API_KEY=${1:?Usage: ./setup.sh <api-key> <azure-endpoint> <deployment-name>}
ENDPOINT=${2:?Usage: ./setup.sh <api-key> <azure-endpoint> <deployment-name>}
DEPLOYMENT=${3:?Usage: ./setup.sh <api-key> <azure-endpoint> <deployment-name>}
NAMESPACE="k8sgpt"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BASE_DIR="$SCRIPT_DIR/../base"

echo "==> Running base install (operator + CronJob)"
bash "$BASE_DIR/install.sh"

echo "==> Creating Azure OpenAI secret"
kubectl create secret generic k8sgpt-azure-secret \
  --from-literal=azure-api-key="$API_KEY" \
  --namespace "$NAMESPACE" \
  --dry-run=client -o yaml | kubectl apply -f -

echo "==> Applying K8sGPT CR"
sed "s|https://AZURE_ENDPOINT_PLACEHOLDER|${ENDPOINT}|g; s|DEPLOYMENT_NAME_PLACEHOLDER|${DEPLOYMENT}|g" \
  "$SCRIPT_DIR/k8sgpt-cr.yaml" | kubectl apply -f -

echo "==> Restarting k8sgpt pod"
kubectl delete pod -n "$NAMESPACE" -l app=k8sgpt --force --grace-period=0 2>/dev/null || true

echo ""
echo "Done! Azure OpenAI backend configured."
echo "  Endpoint: $ENDPOINT"
echo "  Deployment: $DEPLOYMENT"
echo "  kubectl get results -n k8sgpt"
