#!/bin/bash
# Sets up K8sGPT with AWS Bedrock backend
# Usage: ./setup.sh <region> <model-id> [service-account-role-arn]
#
# Examples:
#   ./setup.sh us-east-1 anthropic.claude-3-haiku-20240307-v1:0
#   ./setup.sh us-east-1 amazon.titan-text-lite-v1 arn:aws:iam::123456789:role/k8sgpt-bedrock
#
# Prerequisites:
#   - IRSA configured on the cluster (EKS with OIDC provider)
#   - IAM role with bedrock:InvokeModel permission
#   - Service account annotated with the IAM role ARN
set -e

REGION=${1:?Usage: ./setup.sh <region> <model-id> [service-account-role-arn]}
MODEL_ID=${2:?Usage: ./setup.sh <region> <model-id> [service-account-role-arn]}
ROLE_ARN=${3:-""}
NAMESPACE="k8sgpt"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BASE_DIR="$SCRIPT_DIR/../base"

echo "==> Running base install (operator + CronJob)"
bash "$BASE_DIR/install.sh"

# If a role ARN is provided, annotate the k8sgpt service account for IRSA
if [ -n "$ROLE_ARN" ]; then
  echo "==> Annotating k8sgpt service account with IAM role"
  kubectl annotate serviceaccount k8sgpt -n "$NAMESPACE" \
    eks.amazonaws.com/role-arn="$ROLE_ARN" \
    --overwrite
fi

echo "==> Applying K8sGPT CR (Bedrock backend)"
sed "s|REGION_PLACEHOLDER|${REGION}|g; s|MODEL_ID_PLACEHOLDER|${MODEL_ID}|g" \
  "$SCRIPT_DIR/k8sgpt-cr.yaml" | kubectl apply -f -

echo "==> Restarting k8sgpt pod"
kubectl delete pod -n "$NAMESPACE" -l app=k8sgpt --force --grace-period=0 2>/dev/null || true

echo ""
echo "Done! AWS Bedrock backend configured."
echo "  Region: $REGION"
echo "  Model: $MODEL_ID"
if [ -n "$ROLE_ARN" ]; then
  echo "  IAM Role: $ROLE_ARN"
fi
echo "  kubectl get results -n k8sgpt"
