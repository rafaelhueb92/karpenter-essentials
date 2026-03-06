# 🛠️ Troubleshooting (Karpenter + EKS)

This section collects the highest-signal commands for diagnosing Karpenter scale-up/scale-down issues across:

- 🧊 **Kubernetes objects** (NodePool / NodeClaim / Node)
- 📝 **Karpenter logs** (controller + webhook)
- 🔑 **IAM** (IRSA controller role, node role, and EKS Access Entries)
- 🌐 **AWS networking/discovery** (subnets/SG tags, routing)
- 🚀 **Node bootstrap** (kubelet + cloud-init via SSM)

---

### 🔍 1) Quick health checks

```bash
# General status
kubectl get nodes -o wide
kubectl -n karpenter get pods -o wide

# Karpenter resources
kubectl get nodepools
kubectl get ec2nodeclass
kubectl get nodeclaims

# Pending workloads
kubectl get pods -A --field-selector=status.phase=Pending
```

### 📄 2) Karpenter logs (controller + webhook)

```bash
# Controller: scheduling decisions + AWS API errors
kubectl logs -f -n karpenter -l app.kubernetes.io/name=karpenter -c controller

# Webhook: validation/admission errors
kubectl logs -f -n karpenter -l app.kubernetes.io/name=karpenter -c webhook
```

### 🏗️ 3) NodePool / NodeClass / NodeClaim debugging

```bash
# Why NodePool isn't Ready / why it refuses to provision
kubectl describe nodepool default

# Why EC2NodeClass validation fails (e.g., CreateFleetAuthCheckFailed)
kubectl describe ec2nodeclass default

# NodeClaim lifecycle + events (Pending -> Ready -> Disruption)
kubectl describe nodeclaim <NODECLAIM_NAME>
kubectl get nodeclaims -w
```

> [!TIP]
> **Common signals:**
> - `NodePool Ready=False` often means the referenced **EC2NodeClass** is not Ready.
> - `CreateFleetAuthCheckFailed` usually points to **controller IAM** (missing `ec2:CreateFleet` / `Describe*` / `iam:PassRole`).
> - **Nodeclaim without an associated node** means EC2 launched but **kubelet never registered** (check Access Entry / bootstrap / network).

### 🆔 4) Verify Karpenter IAM Role (IRSA)

```bash
# Confirm the serviceAccount is annotated
kubectl -n karpenter get sa karpenter -o jsonpath='{.metadata.annotations.eks\.amazonaws\.com/role-arn}{"\n"}'

# Confirm the running controller pod identity
kubectl -n karpenter exec -it \
  $(kubectl get pod -n karpenter -l app.kubernetes.io/name=karpenter -o jsonpath='{.items[0].metadata.name}') \
  -- aws sts get-caller-identity
```
**Expected:** ARN contains `assumed-role/<KarpenterControllerRole-...>/...`

### 🚪 5) EKS API Mode: Verify Access Entries

If using EKS Access Management API mode (recommended for EKS 1.30+), the node IAM role **must** have an Access Entry of type `EC2_LINUX`.

```bash
aws eks list-access-entries --cluster-name <CLUSTER_NAME>
```
*(If nodes are `NotReady` and the node role is missing from Access Entries, add it via Terraform or CLI.)*

### 📡 6) Discovery: Subnets and Security Groups

Karpenter discovers AWS resources using tags (typically `karpenter.sh/discovery: <CLUSTER_NAME>`).

```bash
# Check Subnets
aws ec2 describe-subnets \
  --filters "Name=tag:karpenter.sh/discovery,Values=<CLUSTER_NAME>" \
  --query "Subnets[*].{SubnetId:SubnetId,AZ:AvailabilityZone,CIDR:CidrBlock}" \
  --output table

# Check Security Groups
aws ec2 describe-security-groups \
  --filters "Name=tag:karpenter.sh/discovery,Values=<CLUSTER_NAME>" \
  --query "SecurityGroups[*].{GroupId:GroupId,Name:GroupName,VpcId:VpcId}" \
  --output table
```

### 💻 7) Node Bootstrap Inspection (SSM)

If an EC2 instance exists but the node never becomes `Ready`, check bootstrap logs on the instance.

```bash
# Start an SSM session
aws ssm start-session --target <INSTANCE_ID>

# On the instance, check Kubelet and Cloud-Init logs:
journalctl -u kubelet -n 200 --no-pager
sudo cat /var/log/cloud-init-output.log | tail -n 200
```

> [!IMPORTANT]
> **Interpretation:**
> - **Unauthorized errors** ➔ missing/incorrect EKS Access Entry for the node role.
> - **Timeouts to API server** ➔ routing / SG / NACL / VPC endpoint issues.
> - **Bootstrap script missing** ➔ wrong AMI selection.

### ⚖️ 8) Force a scale-up test

Create an unschedulable pod to trigger Karpenter:

```bash
kubectl run karpenter-test \
  --image=public.ecr.aws/eks-distro/kubernetes/pause:3.7 \
  --requests='cpu=1,memory=1Gi'

kubectl get pod karpenter-test -w
kubectl get nodeclaims -w
kubectl get nodes -w
```

**Cleanup:**
```bash
kubectl delete pod karpenter-test
```

### 🔄 9) Restart Karpenter

Apply this after IAM or Policy changes:

```bash
kubectl -n karpenter rollout restart deploy/karpenter
kubectl -n karpenter rollout status deploy/karpenter
```

### 🏷️ 10) Convenience: Karpenter Node Labels

```bash
kubectl get nodes \
  -L karpenter.sh/nodepool \
  -L karpenter.sh/capacity-type \
  -L node.kubernetes.io/instance-type \
  -o wide
```

### 📊 11) Useful UI Tool: eks-node-viewer

Helpful for visualizing node usage, instance types, and churn:

```bash
# Installation (go required)
# go install github.com/awslabs/eks-node-viewer/cmd/eks-node-viewer@latest

eks-node-viewer
```
