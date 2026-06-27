# Device Health Infrastructure

Terraform IaC that provisions three isolated environments (dev / staging / prod)
for the [device-health-api](https://github.com/megke/device-health-api) microservice
on Azure — using reusable modules, remote state, and a CI/CD pipeline that
promotes changes through environments with a manual approval gate on prod.

## Architecture

```
  ┌────────────────────────────────────────────────────────────────────┐
  │  Azure Subscription                                                  │
  │                                                                      │
  │  ┌─── rg-devicehealth-dev ─────────────────────────────────────┐   │
  │  │                                                               │   │
  │  │  VNet (10.0.0.0/16)                                          │   │
  │  │  ├── public subnet  (10.0.1.0/24)  ← Azure Load Balancer    │   │
  │  │  ├── app subnet     (10.0.3.0/24)  ← ACI containers  ──NSG  │   │
  │  │  └── private subnet (10.0.2.0/24)  ← (reserved: future DB)  │   │
  │  │                                                               │   │
  │  │  ACI x1 (0.5 vCPU, 0.5 GB)   Storage (LRS)                  │   │
  │  └───────────────────────────────────────────────────────────────┘   │
  │                                                                      │
  │  ┌─── rg-devicehealth-staging ────────────────────────────────┐   │
  │  │  VNet  │  ACI x2 (1 vCPU, 1 GB)  │  Storage (ZRS)          │   │
  │  └─────────────────────────────────────────────────────────────┘   │
  │                                                                      │
  │  ┌─── rg-devicehealth-prod ───────────────────────────────────┐   │
  │  │  VNet  │  ACI x3 (2 vCPU, 2 GB)  │  Storage (GRS)          │   │
  │  │  Zone-redundant LB public IP   │  prevent_destroy guard      │   │
  │  └─────────────────────────────────────────────────────────────┘   │
  │                                                                      │
  │  ┌─── rg-tfstate-{env} (one per env) ─────────────────────────┐   │
  │  │  Storage Account  →  Blob Container  →  terraform.tfstate    │   │
  │  └─────────────────────────────────────────────────────────────┘   │
  └────────────────────────────────────────────────────────────────────┘
```

## Environment comparison

| Setting                | dev          | staging        | prod              |
|------------------------|--------------|----------------|-------------------|
| Container replicas     | 1            | 2              | 3                 |
| vCPU per container     | 0.5          | 1.0            | 2.0               |
| Memory per container   | 0.5 GB       | 1.0 GB         | 2.0 GB            |
| Storage replication    | LRS          | ZRS            | GRS               |
| Zone-redundant LB IP   | ✗            | ✗              | ✓                 |
| Log Analytics          | ✗            | ✓              | ✓ (90-day retain) |
| prevent_destroy guard  | ✗            | ✗              | ✓                 |
| CPU alert threshold    | 80 %         | 75 %           | 70 %              |
| Apply gate             | auto         | auto           | manual approval   |

## Repository structure

```
device-health-infra/
├── modules/
│   ├── networking/       VNet, subnets, NSG, Azure LB, public IP
│   ├── compute/          Azure Container Instances (device-health-api)
│   └── storage/          Storage account, blob containers, lifecycle policy
├── environments/
│   ├── dev/              main.tf, variables.tf, outputs.tf, terraform.tfvars
│   ├── staging/          (same files, different .tfvars)
│   └── prod/             (same files, prevent_destroy + zone redundancy)
├── backend/
│   └── bootstrap.sh      Creates remote state storage (run once per env)
└── .github/workflows/
    └── terraform.yml     fmt-check → validate → plan (PR) → apply cascade
```

## Quickstart

### Prerequisites

- Azure CLI (`az`) installed and logged in (`az login`)
- Terraform >= 1.6.0
- A GitHub repo with these secrets set:
  `ARM_CLIENT_ID`, `ARM_CLIENT_SECRET`, `ARM_SUBSCRIPTION_ID`, `ARM_TENANT_ID`

### 1. Create remote state storage (once per environment)

```bash
chmod +x backend/bootstrap.sh

make bootstrap-dev       # creates rg-tfstate-dev + storage account
make bootstrap-staging
make bootstrap-prod
```

### 2. Initialise and plan

```bash
make init ENV=dev
make plan ENV=dev
```

Review the plan output carefully — you should see resources to create:
VNet, 3 subnets, NSG, LB, 1× ACI container group, 1× storage account.

### 3. Apply

```bash
make apply ENV=dev       # applies dev (no prompt)
make apply ENV=staging   # applies staging (no prompt)
make apply ENV=prod      # applies prod (prompts for confirmation)
```

### 4. Verify

```bash
make output ENV=dev
# → load_balancer_ip = "20.x.x.x"
# → metrics_endpoint = "http://20.x.x.x/api/v1/status"

curl http://$(terraform -chdir=environments/dev output -raw load_balancer_ip)/health
```

## CI/CD pipeline

On every **pull request**, the pipeline:
1. Runs `terraform fmt -check` across all `.tf` files
2. Validates all three environments in parallel
3. Runs `terraform plan` for each environment and posts the diff as a PR comment

On every **merge to main**:
1. Applies dev automatically
2. Applies staging after dev succeeds
3. Pauses for **manual approval** before applying prod (configure a
   "Required reviewers" rule on the `prod` GitHub Environment)

## Key design decisions

**Separate state per environment** — each environment has its own Azure Storage
Account for remote state. A corrupted or accidentally-applied state in dev has
zero blast radius on prod.

**Modules over copy-paste** — the networking, compute, and storage modules are
called identically from all three environment roots. Adding a new Azure resource
means editing one module, not three environment directories.

**Environment-aware behaviour inside modules** — the networking module detects
`var.environment == "prod"` to enable zone-redundancy on the public IP. The
storage module adjusts soft-delete retention and versioning by environment.
This keeps the caller (environment root) clean while embedding the right
production defaults.

**`prevent_destroy` in prod** — `azurerm_resource_group.main` in
`environments/prod/main.tf` carries a `lifecycle { prevent_destroy = true }`
block. Running `terraform destroy` on prod will error before touching anything.

**Manual approval gate** — the `apply-prod` CI job is linked to a GitHub
Environment named `prod`. Set "Required reviewers" there to any team member;
the pipeline pauses until they click Approve.

## Adding a new Azure resource

1. Add it to the appropriate module under `modules/`
2. Expose any new values via `outputs.tf` in the module
3. Reference the output in `environments/*/main.tf` if needed
4. Run `make validate` — all three environments must pass
5. Open a PR — the plan comment shows exactly what will change in each env
