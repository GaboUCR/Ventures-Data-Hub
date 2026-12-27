# Production infrastructure

This implementation has not been deployed or functionally verified. Application deployment, public ingress, real domain registration, and TLS certificates are out of scope. `example.com` is a documentation placeholder only.

```mermaid
flowchart TB
  Operator[Operator: Terraform and Ansible] -->|SSH restricted to operator IP| Nodes
  Codex[Local sandboxed Codex] -->|logical PRs| GitHub
  subgraph AWS[AWS us-east-1 VPC]
    LB[Internal NLB: TCP 6443]
    subgraph Nodes[Three EC2 nodes in separate AZs]
      N1[K3s server 1: control plane, etcd, runtime]
      N2[K3s server 2: control plane, etcd, runtime]
      N3[K3s server 3: control plane, etcd, runtime]
      N1 <--> N2
      N2 <--> N3
      N3 <--> N1
    end
    LB --> N1
    LB --> N2
    LB --> N3
    N1 --> S3[(Versioned encrypted S3 snapshots)]
    N2 --> S3
    N3 --> S3
    Nodes --> RDS[(Private RDS PostgreSQL Multi-AZ)]
    RDS --> Secrets[Secrets Manager: master credential]
    CloudWatch --> SNS[SNS email alerts]
  end
```

All three K3s servers run the Kubernetes API, control plane and embedded etcd. RDS is separate and is not the K3s datastore. The private NLB uses TCP pass-through and health checks; its DNS name is included in K3s certificates. The first server bootstraps etcd, and the remaining servers join through the NLB. Direct laptop access to the private Kubernetes API requires an SSH tunnel or other authorized private connectivity. TCP checks do not prove Kubernetes readiness, and an NLB can fail open if all targets are unhealthy.

The nodes have public IPv4 addresses; SSH is restricted to the configured IPv4 /32. Database subnets have no internet route and RDS permits PostgreSQL from the node security group. RDS uses encrypted storage, a managed master secret, 14-day automated backups, Multi-AZ and deletion protection. Create a separate least-privilege database user before using the database.

Each node schedules etcd snapshots every 12 hours and uploads them to private versioned S3 using its EC2 instance profile. S3 encrypts objects and expires snapshots and old versions after 30 days; each node keeps five local snapshots. Preserve the original K3s server token separately: it is required to restore snapshots. Versioning is not immutable or cross-account backup protection. EC2 instance credentials may be accessible to workloads unless metadata access is separately restricted; do not run untrusted workloads before reviewing isolation.

CloudWatch alarms cover EC2 status checks, NLB unhealthy targets, RDS CPU and free storage. The email recipient must confirm the SNS subscription. Memory, node disk usage, etcd quorum, snapshot freshness, logs and recovery are not monitored by these alarms.

## Configuration and deployment

Prerequisites: Terraform >= 1.6, Ansible Core, AWS CLI authenticated to the correct account, an existing EC2 key pair in us-east-1, three available AZs, sufficient quotas, SSH connectivity and outbound access to GitHub and S3. Nodes use amd64 Ubuntu and amd64 K3s. Terraform state is local by explicit choice: protect and back up the state and lock files, avoid concurrent use from multiple machines, and never commit state or plans.

1. Copy `terraform/example.tfvars` to `terraform/terraform.tfvars`. Set the administrator IPv4 /32, existing key-pair name and alert email; example values are placeholders.
2. In `terraform/`, initialize Terraform and inspect a plan. Confirm account, region, resource availability and intended changes before applying. RDS creates its master password in Secrets Manager.
3. After approval, apply the reviewed plan and confirm the SNS email subscription.
4. Create `ansible/inventory.ini` from `terraform output -json nodes`, following `inventory.example.ini`. Preserve node order: the first initializes the cluster. Configure the SSH private key locally.
5. Set `K3S_VERSION` to an exact supported release, `K3S_API_ENDPOINT` to `terraform output -raw control_plane_endpoint`, `K3S_BACKUP_BUCKET` to `terraform output -raw etcd_snapshot_bucket`, and `K3S_BACKUP_REGION` to the region. Provide `K3S_TOKEN` as a securely generated secret of at least 32 characters using a secrets manager or protected interactive input. Keep it out of shell history and back it up independently.
6. Run `ansible-playbook -i inventory.ini site.yml` from `ansible/`. The play downloads the selected binary with its published checksum and configures the nodes sequentially.

## Recovery and maintenance

RDS point-in-time recovery creates a separate instance. For etcd, preserve the matching server token and follow the official K3s snapshot restoration procedure: stop peer servers, restore one server, and rejoin the others. Restore modifies cluster state and must be rehearsed in an isolated environment before production use. Back up the token independently of the cluster. Patch and upgrade one K3s server at a time while preserving quorum. Replacing a failed etcd member requires the K3s member replacement procedure; it is not a stateless worker replacement.

The NLB, bucket and RDS have deletion controls. An intentional teardown requires a separate reviewed change; RDS also requires a unique final snapshot identifier. The AMI lookup may change over time; review plans for unexpected EC2 replacements.

## Remaining production gaps

This code has not been tested. There is no automated restore drill, cluster-level monitoring, snapshot freshness alarm, log collection, controlled OS patching, separate workload IAM identities, immutable or cross-account backups, or automatic etcd member replacement. K3s version compatibility, AWS account configuration, backup recovery and all security boundaries require verification before production.
