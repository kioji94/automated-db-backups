# Step 10: Kubernetes (EKS) cluster setup

The cluster is created by `terraform/eks.tf` in step 1 (Kubernetes 1.36, managed node group of 2 x t3.medium in private subnets). The Jenkins EC2 role gets cluster admin through an EKS access entry, so the pipeline needs no stored AWS keys.

## Connect from your laptop
```bash
aws eks update-kubeconfig --region us-east-1 --name advanced-cicd-eks
kubectl get nodes
```
(The `configure_kubectl` Terraform output prints this command.)

Your laptop user is admin because the cluster was created with `bootstrap_cluster_creator_admin_permissions`.

## Jenkins agent access
The `Deploy to EKS` stage runs `aws eks update-kubeconfig` on the agent, using the instance role. Test on the agent as the jenkins user:
```bash
aws sts get-caller-identity
aws eks update-kubeconfig --region us-east-1 --name advanced-cicd-eks
kubectl get nodes
```

## Pull secret for JFrog
Nodes cannot pull from a private JFrog repo without credentials:
```bash
kubectl create namespace demo-app
kubectl -n demo-app create secret docker-registry jfrog-pull-secret \
  --docker-server=<registry-host> --docker-username=<user> --docker-password=<token>
```
The deployment references `jfrog-pull-secret`.

## Kubernetes version
The repo uses EKS Kubernetes 1.36 with kubectl v1.36.7 on the Jenkins servers (kubectl should stay within one minor version of the cluster). EKS supports each version for about 14 months of standard support, then charges extra for extended support, so check the current list before you apply: https://docs.aws.amazon.com/eks/latest/userguide/kubernetes-versions.html

To change it, update `cluster_version` in `terraform/terraform.tfvars` and the two `kubectl` download URLs in `ansible/playbooks/`. The node group follows the cluster version. The monitoring chart (kube-prometheus-stack) is not pinned, so Helm installs the latest release; if it fails on your cluster version, pin an older chart with `--version`.
