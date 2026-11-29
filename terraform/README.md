# Terraform — Intelligent Traffic Management Dashboard

Infrastructure-as-Code for deploying the Traffic Dashboard on AWS EC2.

## Prerequisites

| Tool      | Version    |
|-----------|------------|
| Terraform | ≥ 1.5      |
| AWS CLI   | v2         |

- An AWS account with credentials configured (`aws configure` or environment variables).
- An **existing** EC2 key pair named `traffic-key` (or override via `key_name`).

## Quick start

```bash
# 1. Create your local variables file
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars — set admin_cidr to YOUR_PUBLIC_IP/32
#                         set ssh_private_key_path to the WSL path of your .pem

# 2. Initialise, format, validate
terraform init
terraform fmt
terraform validate

# 3. Plan & apply
terraform plan -out=tfplan
terraform apply tfplan

# 4. Destroy when not in use (saves credits!)
terraform destroy
```

> **⚠️ Warning:** Always run `terraform destroy` when the servers are not in
> use. EC2 instances, EBS volumes, and public IPv4 addresses all consume
> credits or incur charges while they exist.

## Ports opened

| Port  | Server  | Source        | Purpose                    |
|-------|---------|---------------|----------------------------|
| 22    | App     | `admin_cidr`  | SSH                        |
| 80    | App     | `0.0.0.0/0`  | HTTP (Nginx → Flask)       |
| 3000  | App     | `admin_cidr`  | Grafana                    |
| 9090  | App     | `admin_cidr`  | Prometheus                 |
| 30080 | App     | `admin_cidr`  | k3s NodePort               |
| 6443  | App     | `admin_cidr`  | k3s API                    |
| 22    | Jenkins | `admin_cidr`  | SSH                        |
| 8080  | Jenkins | `admin_cidr`  | Jenkins UI                 |

All outbound traffic is allowed on both servers.

## Resources that may consume credits or incur charges

| Resource             | Detail                                       |
|----------------------|----------------------------------------------|
| EC2 instances        | `t3.medium` (app) + `t3.small` (jenkins)     |
| EBS volumes          | 30 GB gp3 (app) + 20 GB gp3 (jenkins)        |
| Public IPv4 addresses| One per instance (charged since Feb 2024)     |
| Data transfer        | Outbound data beyond the free tier allowance  |

Destroy the infrastructure when not in use to minimise costs.

## Ansible inventory

`terraform apply` auto-generates `../ansible/inventory/aws.yml` with the
public IPs of both servers. This file is **git-ignored** and should never be
committed (it contains live IP addresses).

## Remote backend (optional)

A commented-out S3 backend block is in `versions.tf`. To enable it:
1. Create an S3 bucket for state storage.
2. Uncomment the block and fill in the bucket name.
3. Run `terraform init -migrate-state`.
