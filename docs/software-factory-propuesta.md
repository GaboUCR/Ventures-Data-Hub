# Infrastructure factory architecture

The scope is infrastructure only. The operator runs Codex CLI locally with a conservative sandbox and authenticates GitHub CLI. One agent implements and verifies each change and separates work into logical pull requests. Agents do not deploy or apply Terraform without authorization. All code and documentation are in English.

```mermaid
flowchart TB
  Agent[Local Codex CLI] -->|logical pull requests| GH[GitHub]
  Operator -->|Terraform and Ansible| AWS
  subgraph AWS[AWS us-east-1 VPC]
    LB[Internal NLB: TCP 6443]
    N1[EC2 AZ1: K3s server, control plane, etcd]
    N2[EC2 AZ2: K3s server, control plane, etcd]
    N3[EC2 AZ3: K3s server, control plane, etcd]
    LB --> N1
    LB --> N2
    LB --> N3
    N1 <--> N2
    N2 <--> N3
    N3 <--> N1
    N1 --> S3[(Encrypted versioned etcd snapshots in S3)]
    N2 --> S3
    N3 --> S3
    Nodes[Node security group] --> RDS[(Private RDS PostgreSQL Multi-AZ)]
    CW[CloudWatch alarms] --> SNS[SNS email]
  end
```

Terraform defines the VPC, EC2, security groups, internal NLB, S3 snapshot storage, node IAM permissions, private RDS and basic CloudWatch/SNS alerts. Ansible installs K3s and configures the stable endpoint and scheduled backups. See [the infrastructure guide](../infrastructure/README.md) for setup, recovery and remaining production gaps. RDS is not the K3s datastore. `example.com` is a mock domain and does not create DNS or certificates.

Terraform state is local by decision. No AWS deployment, functional verification or recovery drill has been performed. Split work into logical PRs for networking/compute, database, control plane/backups, monitoring and operations. Do not describe the infrastructure as verified production-ready before outstanding checks and operational controls are complete.
