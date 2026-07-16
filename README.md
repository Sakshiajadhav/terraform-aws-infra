# AWS Production Infrastructure with Terraform

A hands-on AWS infrastructure project built with Terraform, provisioning a VPC, Application Load Balancer, Auto Scaling Group, and EC2 instances, with a stateless Flask application deployed via Gunicorn and systemd.

Built as a portfolio project to demonstrate real infrastructure-as-code experience — every design decision here was made deliberately and can be explained, not copy-pasted from a tutorial.

## Architecture

```
Internet
   |
   v
Application Load Balancer (port 80)
   |
   v
Target Group (port 8000, health check: /health)
   |
   v
Auto Scaling Group (min 1, max 2, t3.micro)
   |
   v
EC2 Instance
   - Gunicorn (2 workers, port 8000)
   - Flask app (app:app)
   - Managed by systemd (auto-restart on crash)
```

**Network:** custom VPC (`10.0.0.0/16`) with two public subnets across two availability zones (`ap-south-1a`, `ap-south-1b`), an Internet Gateway, and a route table directing all outbound traffic through the IGW.

**Security:** two-tier security group design — the ALB security group accepts HTTP from the internet (`0.0.0.0/0`) on port 80; the EC2 security group accepts traffic only from the ALB's security group on port 8000, never directly from the internet. The application server is never publicly reachable.

## Repositories

- **Infrastructure (this repo):** [terraform-aws-infra](https://github.com/Sakshiajadhav/terraform-aws-infra)
- **Application:** [flask-app](https://github.com/Sakshiajadhav/flask-app)

Kept as two separate repositories deliberately — infrastructure and application code have different lifecycles, different failure modes, and mixing them would trigger irrelevant CI runs and muddy the commit history for both.

## What's deployed

### Networking (`vpc.tf`)
- VPC with DNS support and hostnames enabled
- Two public subnets in separate AZs for high availability
- Internet Gateway + public route table

### Security (`security_groups.tf`)
- ALB security group: inbound 80 from anywhere
- EC2 security group: inbound 8000 from the ALB security group only

### Compute (`launch_template.tf`, `autoscaling.tf`)
- Launch template using the latest Ubuntu 24.04 AMI (queried dynamically, not hardcoded)
- `t3.micro` instances (free-tier eligible in `ap-south-1`; `t2.micro` is not)
- Auto Scaling Group: min 1, max 2, desired 1, spread across both subnets
- `user_data.sh` bootstraps every instance from scratch on boot

### Load Balancing (`alb.tf`)
- Application Load Balancer, internet-facing, listening on port 80
- Target group forwarding to port 8000, health-checked on `/health`

### Application deployment
- Flask app: four endpoints (`/`, `/health`, `/api/info`, `/api/status`), fully stateless, zero external dependencies (no database) so every ASG-replaced instance behaves identically
- Served via **Gunicorn** (2 worker processes, matching the t3.micro's 2 vCPUs) — not Flask's development server, which is single-threaded and not production-safe
- Managed by a **systemd** unit (`gunicorn.service`) — restarts automatically on crash, starts automatically on boot
- `user_data.sh` installs all dependencies, clones the app repo, sets up a Python virtual environment, writes the systemd unit file, and starts the service — fully automated, no manual SSH configuration required

## Key design decisions

**Why systemd *and* user_data, not just one:** they solve different failure modes. `systemd` keeps an already-configured instance's service running (restarts on crash, starts on reboot). `user_data` is what rebuilds that configuration from nothing on a brand-new instance — which is exactly what happens every time the Auto Scaling Group replaces an unhealthy instance. A fresh instance has no systemd unit file until `user_data` writes one.

**Why the health check hits `/health`, not `/`:** a health check should verify only that the server process is alive and responsive — it should never share a code path with business logic that could independently slow down or fail. `/` returns a welcome message and does a hostname lookup; `/health` does nothing but return `{"status": "ok"}`.

**Why the target group forwards to port 8000, not 80:** Gunicorn binds to an unprivileged port (8000) rather than port 80, which would require running the process as root — a security anti-pattern. The ALB is the only component exposed on port 80; it forwards internally to 8000.

**Why 2 Gunicorn workers:** matches the t3.micro's 2 vCPUs. More workers than CPU cores adds process-switching overhead without real benefit for CPU-bound work (which this app is — no database, no I/O waits); fewer would under-utilize the second core.

## Cost

All resources used are free-tier eligible in `ap-south-1` at the time of writing:
- 1x `t3.micro` EC2 instance
- 1x Application Load Balancer
- Standard VPC networking components (no cost)

**Every session ends with `terraform destroy`.** No resources are left running between working sessions.

## Getting started

```bash
# Bootstrap remote state (one-time)
cd bootstrap
terraform init
terraform apply

# Deploy infrastructure
cd ../main-infra
terraform init
terraform plan
terraform apply

# Verify
curl http://<alb-dns-name>/health

# Tear down
terraform destroy
```

## Tech stack

Terraform · AWS (VPC, EC2, ALB, ASG, S3, DynamoDB) · Python / Flask · Gunicorn · systemd · Git

## Status

Phases 1–5 complete: tooling setup, remote state, networking, compute/load balancing, and application deployment — verified end-to-end via a live `terraform apply`, a passing ALB health check, and a public `curl` request routed through the full stack, followed by `terraform destroy`.

Planned next: monitoring (Prometheus/Grafana), CI/CD (GitHub Actions), and expanded documentation.


## Evidence

**Remote state backend initialized (S3 + DynamoDB):**
![Remote state init](screenshots/remote-state-init.png)

**Bug fix: t2.micro is not free-tier eligible in ap-south-1, corrected to t3.micro:**
![t3.micro fix](screenshots/t3-micro-fix.png)

**EC2 instance running, passing status checks:**
![EC2 running](screenshots/ec2-running.png)

**Auto Scaling Group capacity and launch template:**
![ASG details](screenshots/asg-details.png)

**Terraform apply — 15 resources created:**
![Terraform apply complete](screenshots/terraform-apply-complete.png)

**ALB target group healthy on port 8000, after fixing the port mismatch:**
![Target group healthy](screenshots/target-group-healthy.png)

**End-to-end verification via public ALB DNS name:**
![Curl verification](screenshots/curl-verification.png)

**Terraform destroy — clean teardown, 15 resources destroyed:**
![Terraform destroy complete](screenshots/terraform-destroy-complete.png)