# Project 03: High-Availability VPC, ALB & EC2 Auto Scaling

A multi-AZ, self-healing web architecture on **AWS Free Tier** provisioned with **Terraform**. It includes a custom VPC, public subnets across multiple Availability Zones, an Application Load Balancer (ALB), an EC2 Auto Scaling Group (ASG) with CPU target tracking, **IMDSv2** enforcement, and **SSH-less administration via AWS Systems Manager (SSM) Session Manager**.

---

## Architecture Overview

```mermaid
flowchart TB
    Internet["Internet Traffic (HTTP :80)"] --> ALB["Application Load Balancer\n(Multi-AZ Public Subnets)"]
    ALB -->|"Health Check /health"| EC2A["EC2 t2.micro / t3.micro (AZ-a)\nNginx + SSM Agent"]
    ALB -->|"Health Check /health"| EC2B["EC2 t2.micro / t3.micro (AZ-b)\nNginx + SSM Agent"]
    ASG["Auto Scaling Group\n(min=1, desired=2, max=3\nTarget CPU 60%)"] -.->|"Manages"| EC2A
    ASG -.->|"Manages"| EC2B
    SSM["AWS SSM Session Manager\n(Zero SSH Port 22 Open)"] -.->|"IAM Role"| EC2A
```

---

## Key Features & Design Decisions

1. **Zero SSH Port 22 Exposure:** EC2 instances have no SSH key pair and no inbound port 22 rule. Operators connect securely via **AWS Systems Manager Session Manager** using an attached IAM instance profile.
2. **IMDSv2 Enforced:** Instance metadata options enforce `http_tokens = "required"` to protect against SSRF credential theft.
3. **Free Tier Cost Optimization (No NAT Gateway):** Because a NAT Gateway typically costs around ~$32/month outside Free Tier, instances reside in public subnets for outbound package updates while the EC2 Security Group restricts inbound HTTP traffic (`:80`) strictly to the **ALB Security Group**.
4. **High Availability & Auto Scaling:** Traffic is distributed across multiple Availability Zones via ALB health checks (`/health`), while an Auto Scaling Group (`min = 1`, `desired = 2`, `max = 3`) scales based on a **60% CPU target tracking** policy and replaces unhealthy instances automatically.

---

## Project Structure

```text
.
├── README.md
├── screenshots/
│   ├── 01-terraform-apply.png
│   ├── 02-load-balancing-test.png
│   ├── 03-alb-target-group-healthy.png
│   ├── 04-zero-ssh-security-group.png
│   ├── 05-ssm-session-manager.png
│   └── 06-asg-and-terraform-destroy.png
└── terraform/
    ├── main.tf
    ├── variables.tf
    ├── outputs.tf
    └── terraform.tfvars.example
```

---

## Prerequisites

- **AWS Account** with active Free Tier eligibility
- **AWS CLI** configured (`aws configure` / `aws sts get-caller-identity`)
- **Terraform** (`>= 1.5`)
- **Git**

---

## Quick Start

### 1. Configure Variables & Deploy

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
terraform init
terraform validate
terraform apply
```

### 2. Test Load Balancing Across Availability Zones

```bash
ALB_URL=$(terraform output -raw alb_dns_name)
for i in {1..6}; do
  echo "--- Request $i ---"
  curl -s "http://$ALB_URL" | grep -E "Instance ID|Availability Zone"
done
```

### 3. Connect Without SSH (SSM Session Manager)

In the **AWS Console**:
1. Go to **EC2** -> **Instances**.
2. Select a running instance and click **Connect**.
3. Open the **Session Manager** tab and click **Connect**.

---

## Free Tier Cost Breakdown

| Service / Resource | Free Tier Allowance (First 12 Months) | Notes |
| :--- | :--- | :--- |
| **EC2 (`t2.micro` / `t3.micro`)** | 750 hours/month | 2 instances running continuously use ~375 wall-clock hours/month (within limit when kept within monthly Free Tier hours). |
| **Application Load Balancer** | 750 hours/month + 15 LCUs | Free within monthly limits. |
| **VPC, Subnets, IGW, Security Groups, SSM** | Free | No NAT Gateway provisioned. |

---

## Screenshots & Verification

### 1. Terraform Apply
![Terraform Apply](screenshots/01-terraform-apply.png)

### 2. Multi-AZ Load Balancing Test
![Load Balancing Test](screenshots/02-load-balancing-test.png)

### 3. ALB Target Group Health Check
![ALB Target Group Healthy](screenshots/03-alb-target-group-healthy.png)

### 4. Security Group (No Port 22, HTTP Restricted to ALB SG)
![Zero SSH Security Group](screenshots/04-zero-ssh-security-group.png)

### 5. SSM Session Manager Access
![SSM Session Manager](screenshots/05-ssm-session-manager.png)

### 6. Resource Cleanup
![Terraform Destroy](screenshots/06-asg-and-terraform-destroy.png)

---

## Cleanup

Destroy all provisioned AWS resources when finished testing to avoid unexpected charges:

```bash
cd terraform
terraform destroy
```

---

## Resume / CV Bullet Point

> *Designed and provisioned a multi-AZ high-availability web tier on AWS using Terraform (custom VPC, ALB, EC2 Auto Scaling with CPU target tracking), enforcing IMDSv2 and SSH-less administration via AWS SSM Session Manager.*
