# Agent instructions

## Scope and workflow

The current factory scope is production AWS infrastructure only. Do not modify frontend, backend, application deployment, or application behavior unless explicitly requested. Read `docs/engineering-map.md`, `docs/software-factory-propuesta.md`, and `infrastructure/README.md` before changing infrastructure.

The operator runs Codex CLI locally in a conservative sandbox and authenticates GitHub CLI. Implement and verify each assigned change in the same working context. Inspect existing code and preserve unrelated changes. Split the implementation into reviewable logical blocks and create separate pull requests when requested. Report verification evidence and limitations in each PR. Never merge, deploy, apply, or destroy infrastructure without explicit authorization.

All code, comments, identifiers, documentation, commit messages, and pull requests must be in English. Do not expose credentials in output, Git, state, plans, or pull requests; use least privilege and safe test data. GitHub network operations may require sandbox approval.

## Architecture

The target is AWS us-east-1 with three K3s servers, each running a control plane and embedded etcd, plus a separate private RDS PostgreSQL instance. RDS is not the K3s datastore. `example.com` is a placeholder only. The current code is a draft, not a verified production deployment. Keep architecture diagrams and operational documentation synchronized with actual implementation and clearly label planned features.

## Verification

For Terraform changes, run `terraform fmt -check -recursive`, `terraform init -backend=false`, and `terraform validate` in `infrastructure/terraform`. An account-specific plan requires credentials and must be reviewed. For Ansible changes, run `ansible-playbook -i inventory.example.ini site.yml --syntax-check` in `infrastructure/ansible`, then check idempotence and cluster behavior in a disposable environment when available. Verify security boundaries, recovery, and backup restoration in an isolated environment before claiming production readiness. Never treat syntax, validation, or a plan as proof of functional deployment. If tools, credentials, or a safe environment are unavailable, report exactly what was not run and why.
