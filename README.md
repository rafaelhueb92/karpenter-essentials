# Karpenter Essentials — Terraform

![Karpenter](./images/karpenter.png)

Terraform configuration that provisions an EKS cluster and all AWS infrastructure required to run **Karpenter**, the open-source Kubernetes node autoscaler.

> **Troubleshooting?** See [TSHOOT.md](./TSHOOT.md) for diagnostic commands covering logs, IAM, networking, and node bootstrap.

---

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│                        AWS Account                          │
│                                                             │
│   ┌─────────────┐      IRSA       ┌─────────────────────┐  │
│   │  Karpenter  │ ──────────────► │ KarpenterController │  │
│   │    Pod      │                 │       Role          │  │
│   └─────────────┘                 └─────────────────────┘  │
│          │                                  │               │
│          │ launches                         │ iam:PassRole  │
│          ▼                                  ▼               │
│   ┌─────────────┐                 ┌─────────────────────┐  │
│   │  EC2 Node   │ ◄─────────────  │  KarpenterNode Role │  │
│   │  (Spot/OD)  │   instance      └─────────────────────┘  │
│   └─────────────┘   profile                                 │
│                                                             │
│   ┌──────────────────────────────────────────────────────┐  │
│   │               Interruption Handling                  │  │
│   │  EventBridge ──► SQS Queue ──► Karpenter Controller │  │
│   │  (Spot warn / Rebalance / State change / Health)     │  │
│   └──────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────┘
```

---

## File Structure

| File                                  | Description                                                    |
| ------------------------------------- | -------------------------------------------------------------- |
| `eks.tf`                              | EKS cluster via `terraform-module-eks-poc`                     |
| `data.tf`                             | Data sources — caller identity, region, EKS cluster, OIDC cert |
| `locals.tf`                           | Local values (OIDC issuer URL)                                 |
| `providers.tf`                        | OIDC provider resource for IRSA                                |
| `iam.karpenter.node.tf`               | KarpenterNodeRole + managed policy attachments                 |
| `iam.karpenter.controller.tf`         | KarpenterControllerRole + inline policy                        |
| `data.policy.karpenter.controller.tf` | IAM policy documents (trust + permissions)                     |
| `sqs.tf`                              | SQS interruption queue                                         |
| `eventbridge.tf`                      | EventBridge rules → SQS for interruption events                |
| `karpenter.tf`                        | Karpenter Helm chart deployment                                |
| `karpenter.crds.tf`                   | Karpenter CRD installation                                     |
| `karpenter.resources.tf`              | NodePool and EC2NodeClass resources                            |
| `karpenter.eks.access.entry.tf`       | EKS Access Entry for node IAM role                             |
| `tags.tf`                             | Common resource tags                                           |
| `outputs.tf`                          | kubectl configuration command                                  |

---

## IAM Roles

### KarpenterNodeRole

Assumed by EC2 instances that Karpenter launches via an instance profile.

| Policy                               | Purpose                              |
| ------------------------------------ | ------------------------------------ |
| `AmazonEKSWorkerNodePolicy`          | Register node with EKS control plane |
| `AmazonEKS_CNI_Policy`               | Configure VPC networking (ENIs)      |
| `AmazonEC2ContainerRegistryReadOnly` | Pull images from ECR                 |
| `AmazonSSMManagedInstanceCore`       | SSM Session Manager access           |

Trust: `ec2.amazonaws.com` (defined in `policies/node-trust-policy.json`)

---

### KarpenterControllerRole

Assumed by the Karpenter pod via **IRSA** (IAM Roles for Service Accounts).

Trust: OIDC federated, scoped to `system:serviceaccount:karpenter:karpenter`

Key permissions:

- `ec2:RunInstances` / `ec2:CreateFleet` — launch new nodes
- `ec2:TerminateInstances` / `ec2:DeleteLaunchTemplate` — clean up nodes
- `iam:PassRole` — attach KarpenterNodeRole to new instances
- `iam:CreateInstanceProfile` / `iam:DeleteInstanceProfile` — manage instance profiles
- `sqs:ReceiveMessage` / `sqs:DeleteMessage` — consume interruption events
- `eks:DescribeCluster` — discover cluster configuration

---

## Interruption Handling

Karpenter listens to an SQS queue fed by 4 EventBridge rules:

| Event                     | Source       | Trigger                          |
| ------------------------- | ------------ | -------------------------------- |
| Spot Interruption Warning | `aws.ec2`    | 2-min notice before Spot reclaim |
| Rebalance Recommendation  | `aws.ec2`    | Spot instance at elevated risk   |
| Instance State Change     | `aws.ec2`    | Instance stopping/terminated     |
| AWS Health Event          | `aws.health` | Scheduled maintenance/retirement |

When an event arrives, Karpenter **cordons and drains** the affected node before AWS terminates it, allowing pods to reschedule gracefully.

---

## Prerequisites

- Terraform >= 1.5.0
- AWS CLI configured (`aws sts get-caller-identity`)
- `kubectl` installed

---

## Usage

```bash
# 1. Initialize
terraform init

# 2. Review
terraform plan

# 3. Apply (~10–15 min for EKS control plane)
terraform apply

# 4. Configure kubectl
terraform output -raw context | bash
```

---

## Testing — Scale-Up & Scale-Down

The `test/` directory contains scripts to validate Karpenter's autoscaling behaviour in your cluster.

### Files

| File                  | Description                                                                                                                |
| --------------------- | -------------------------------------------------------------------------------------------------------------------------- |
| `karpenter-test.yaml` | Deployment manifest for the `inflate` workload (pause container, 1 CPU + 1Gi per replica)                                  |
| `inflate-test.sh`     | End-to-end test: deploys inflate, scales to 10 replicas to force node provisioning, then scales to 0 to trigger scale-down |

### Running the test

```bash
cd test/

# Deploy the inflate workload and run the full scale-up/down cycle
bash inflate-test.sh
```

The script will:

1. Apply `karpenter-test.yaml` (0 replicas initially)
2. Scale the `inflate` deployment to **10 replicas** — each requiring 1 CPU + 1Gi, forcing Karpenter to provision new nodes
3. Watch pods and nodes for ~60 seconds while nodes come up
4. Scale back to **0 replicas** and watch Karpenter consolidate/remove the nodes

### Scale-down in action

The screenshot below shows Karpenter detecting that nodes are underutilised after scaling down and automatically terminating them:

![Karpenter Scale-Down](./images/scaledown.png)

---

## Teardown

```bash
terraform destroy
```

> Always destroy PoC clusters when not in use — EKS costs ~$0.17/hr minimum.
