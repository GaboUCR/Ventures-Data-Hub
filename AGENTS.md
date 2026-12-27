# Agent instructions

## Mission and workflow

Implement the assigned feature or fix and verify it in the same working context. First inspect relevant code, existing changes, and the task's acceptance criteria. Preserve unrelated work. Make the smallest complete change consistent with the architecture, then run relevant checks and exercise the changed behavior. Report commands, outcomes, and any verification gaps honestly; never claim success based only on code inspection.

Work in a task branch. The operator runs Codex CLI locally with a conservative sandbox and authenticates GitHub CLI. Split the infrastructure implementation into reviewable logical blocks and create multiple pull requests when requested; never merge, deploy, apply or destroy infrastructure without explicit authorization. Do not print, commit, or transmit credentials. Do not expose secrets in logs, Terraform state, plans, Helm values, or pull requests. Keep all code, comments, identifiers, commit messages, pull requests, and Markdown documentation in English.

Read `docs/engineering-map.md` for the project map, architecture decisions, and verification instructions. Read `infrastructure/README.md` before infrastructure changes. Infrastructure is a draft, not an approved production design. Do not assume Kubernetes, databases, credentials, network access, or external services are available.

## Project layout

- `venture-frontend/`: Next.js application; pnpm lockfile; source in `src/`.
- `backend/`: FastAPI, SQLAlchemy/PostgreSQL, Stripe and GA4 integrations, and Celery with Redis.
- `backend/helm/ace-backend/`: backend Kubernetes chart; current values contain placeholders and are not production-ready.
- `infrastructure/terraform/`: draft AWS network and EC2 resources.
- `infrastructure/ansible/`: draft K3s setup; three K3s servers are intended to run the control plane and embedded etcd. RDS PostgreSQL is separate from the K3s datastore.

## Verification

Choose checks according to the changed components and document prerequisites and failures. For frontend changes run `pnpm lint` and `pnpm build` in `venture-frontend/` when dependencies are available, and exercise the relevant screen and API behavior. For backend changes verify Python imports and exercise the relevant API/ETL flows with isolated test data and test credentials; the existing scripts named `test_*` are integration scripts, not a comprehensive automated suite. Never run them against production data. For Terraform run `terraform fmt -check -recursive`, `terraform init -backend=false`, and `terraform validate` in its directory; a real plan requires account configuration and must be reviewed. For Ansible run `ansible-playbook -i inventory.example.ini site.yml --syntax-check`, then verify idempotence and cluster behavior in a disposable environment when available. For Helm changes run `helm lint backend/helm/ace-backend` and inspect rendered manifests with non-secret test values.

Do not infer successful integration from lint or compilation. If a service, tool, credential, or safe environment is unavailable, state exactly what was not run and why. Never invent or output production secrets. For infrastructure or architectural changes update the diagram and document failure, recovery, and cost implications.
