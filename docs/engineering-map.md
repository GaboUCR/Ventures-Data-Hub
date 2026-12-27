# Infrastructure engineering map

The active factory scope is AWS infrastructure only. Application frontend, backend, and deployment are excluded from this phase. The target is a production K3s cluster on three EC2 instances and a separate RDS PostgreSQL database in us-east-1. See [the architecture and PR blocks](software-factory-propuesta.md) and [the infrastructure guide](../infrastructure/README.md).

## Execution model

The operator runs Codex CLI locally inside its sandbox and authenticates GitHub CLI. The same agent implements and verifies each logical change, then prepares separate reviewable PRs. Agents do not apply or destroy infrastructure. Access to GitHub may require sandbox network approval.

## Repository layout

- `infrastructure/terraform/`: VPC, EC2, security groups, private RDS, internal NLB, snapshot storage, IAM and basic alerts.
- `infrastructure/ansible/`: draft K3s server configuration and sequential bootstrap.
- `infrastructure/README.md`: operating assumptions and gaps.
- `docs/software-factory-propuesta.md`: architecture, control-plane placement and implementation blocks.

## Verification

Run the commands from the listed directories; install tools separately. Record actual outcomes and prerequisites in each PR.

```sh
cd infrastructure/terraform
terraform fmt -check -recursive
terraform init -backend=false
terraform validate
```

A plan needs authenticated AWS access and real input variables. It must be reviewed before any apply. State and plan files may contain sensitive data; do not commit them.

```sh
cd infrastructure/ansible
ansible-playbook -i inventory.example.ini site.yml --syntax-check
```

In a disposable environment, verify Ansible idempotence, three Ready K3s nodes, control-plane quorum and recovery, private RDS connectivity and denial from unauthorized sources, and backup restoration. Production readiness also requires off-host etcd backups, endpoint and recovery design, secure remote state, monitoring and alerts. These functional checks have not yet been performed.
