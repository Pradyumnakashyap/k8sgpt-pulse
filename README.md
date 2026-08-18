# k8sgpt-pulse

Automated Kubernetes cluster health analysis using K8sGPT with multiple AI backend options. Runs an hourly analysis cycle and stores findings as K8sGPT Result CRDs — no external notifications, just always-fresh cluster diagnostics.

Supports self-hosted inference (Ollama + Llama), Azure OpenAI, and AWS Bedrock.

## Architecture

```
┌──────────────────────────────────────────────────────┐
│  CronJob (hourly)                                    │
│  1. Delete stale results                             │
│  2. Restart k8sgpt pod (triggers fresh analysis)     │
│  3. Wait for results to populate                     │
│  4. Results stored as K8sGPT Result CRDs             │
└──────────────────────────────────────────────────────┘
         │                    │                    │
         ▼                    ▼                    ▼
┌──────────────┐   ┌──────────────────┐   ┌─────────────────┐
│ Ollama       │   │ Azure OpenAI     │   │ AWS Bedrock     │
│ (local LLM)  │   │ (gpt-4.1-mini)   │   │ (Claude/Titan)  │
│ llama3.2:1b  │   │                  │   │                 │
└──────────────┘   └──────────────────┘   └─────────────────┘
```

## Structure

```
k8sgpt-pulse/
├── base/                    # Core k8sgpt-operator install + CronJob
│   ├── install.sh           # Install operator + deploy CronJob
│   ├── cronjob.yaml         # Hourly CronJob to refresh analysis
│   └── rbac.yaml            # ServiceAccount + permissions
├── ollama/                  # Self-hosted Ollama + Llama model
│   ├── install.sh           # Full setup: Ollama + model pull + operator + CR
│   ├── ollama.yaml          # Ollama Deployment + Service
│   └── k8sgpt-cr.yaml      # K8sGPT CR using localai backend
├── azure/                   # Azure OpenAI integration
│   ├── setup.sh             # Create secret + apply CR
│   └── k8sgpt-cr.yaml      # K8sGPT CR using azureopenai backend
├── bedrock/                 # AWS Bedrock integration
│   ├── setup.sh             # Create IRSA-based secret + apply CR
│   └── k8sgpt-cr.yaml      # K8sGPT CR using amazonbedrock backend
└── README.md
```

## Quick Start

### Option 1: Ollama (self-hosted, no cloud dependency)

```bash
cd ollama
./install.sh
```

Deploys Ollama, pulls `llama3.2:1b`, installs the k8sgpt-operator, applies the CR, and sets up the hourly CronJob.

### Option 2: Azure OpenAI

```bash
cd azure
./setup.sh <api-key> <endpoint> <deployment-name>
```

### Option 3: AWS Bedrock

```bash
cd bedrock
./setup.sh <region> <model-id> [iam-role-arn]
```

Requires IRSA (IAM Roles for Service Accounts) with `bedrock:InvokeModel` permission.

## How It Works

The CronJob runs every hour and:
1. Deletes any stale results older than 2 hours
2. Deletes the k8sgpt pod to trigger a fresh analysis cycle
3. Waits for the pod to become ready
4. Waits for results to appear as `Result` CRDs
5. Results are left in place for consumption

No external notifications — results live in the cluster as CRDs. Consume them however you want (Grafana dashboard, custom controller, kubectl, etc.).

## Viewing Results

```bash
# List all current analysis results
kubectl get results -n k8sgpt

# Get details of a specific result
kubectl get result <name> -n k8sgpt -o yaml

# Watch for new results
kubectl get results -n k8sgpt -w
```

## Prerequisites

- Kubernetes cluster with Helm 3
- For Ollama: node with ~12Gi RAM available
- For Azure: Azure OpenAI resource + API key
- For Bedrock: IRSA-enabled EKS cluster + IAM role with Bedrock access
