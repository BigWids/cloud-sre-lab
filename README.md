# cloud-sre-lab

Multi-cloud infrastructure as code with Terraform: an Azure environment, an AWS environment and Datadog monitoring, all defined in code, reviewed in pull requests and checked by CI.

Built as a working lab for SRE and platform engineering practice: reusable modules, least-privilege access, remote state and monitors as code.

## What's here

```
cloud-sre-lab/
├── modules/
│   ├── azure-network/   VNet, subnets (for_each), NSG, NSG associations
│   └── aws-network/     VPC, public subnets, IGW, route table, security group
├── envs/
│   ├── azure-lab/       Resource group + network module + Ubuntu VM with managed identity
│   └── aws-lab/         Network module + EC2 with an IAM instance role that reads one S3 bucket
├── datadog/             Host monitors and agent heartbeat, routed to Slack
├── docs/adr/            Architecture decision records
└── .github/workflows/   fmt + validate on every pull request
```

## Design choices

| Choice | Why |
| --- | --- |
| Shared modules, thin environments | The same network module can back dev, stage and prod with different inputs |
| `for_each` over `count` | Keys stay stable, so adding a subnet doesn't force others to be rebuilt |
| SSH only from `admin_cidr` | No open 0.0.0.0/0 inbound rules anywhere |
| Managed identity (Azure) and instance role (AWS) | No credentials stored on servers |
| IMDSv2 required on EC2 | Blocks the common metadata-credential theft path |
| Monitors in Terraform | Alerts are reviewed, versioned and reproducible like any other change |
| Secrets via env vars and git-ignored tfvars | Nothing sensitive is committed |

See [ADR 0001](docs/adr/0001-remote-state.md) for how state is stored.

## Run it

Prereqs: Terraform 1.10+, Azure CLI, AWS CLI, an SSH key (`ssh-keygen -t ed25519`).

```bash
# Azure
az login
cd envs/azure-lab
cp terraform.tfvars.example terraform.tfvars   # fill in subscription_id and admin_cidr
terraform init
terraform plan
terraform apply
terraform destroy                              # when finished, to avoid charges

# AWS
aws configure
cd ../aws-lab
cp terraform.tfvars.example terraform.tfvars
terraform init && terraform plan && terraform apply
terraform destroy

# Datadog
export DD_API_KEY=... DD_APP_KEY=...
cd ../../datadog
terraform init && terraform apply
```

Verify the AWS instance role works (no keys on the box):

```bash
ssh ec2-user@<ip>
aws sts get-caller-identity
aws s3 ls s3://<logs_bucket output>
```

## CI

Every pull request runs `terraform fmt -check`, `init -backend=false` and `validate` for each root module. A plan job with cloud credentials (OIDC, no stored keys) is the next step.

## Verified in a live deployment

Both environments were applied, tested from inside the instances, and destroyed.

| Check | Azure | AWS |
| --- | --- | --- |
| Resources created | 8 | 13 |
| SSH from allowed IP only | ✅ | ✅ |
| Identity without stored keys | Managed identity via instance metadata | IAM role (`assumed-role/role-lab-ec2`) |
| Least privilege | — | Write to bucket: denied · List all buckets: denied · Read own bucket: allowed |
| Metadata hardening | — | IMDSv2 enforced (tokenless request returns `401`) |
| Clean teardown | 8 destroyed | 13 destroyed |

## Operational notes

Issues hit while running this in a real Azure subscription, and how they were handled.

| Issue | Diagnosis | Resolution |
| --- | --- | --- |
| `SkuNotAvailable` on VM create (B1s, B2ats_v2, D2s_v5 across eastus, eastus2, centralus) | Regional capacity restriction on the subscription, not a code fault | Wrote a probe loop that tests region and size pairs with throwaway VMs; size and region are variables, so the fix was a tfvars change with no code edits |
| Region change planned 7 add / 6 destroy | `location` forces replacement; the subnet has no location, so it wasn't replaced with its parent VNet, which would leave orphaned state | Clean `destroy` then `apply` instead of an in-place replace |
| "Provider produced inconsistent result" on subnet | Azure eventual consistency: resource read back before it was visible | `terraform state list` to confirm the partial build, then re-ran `apply`, which created only the 4 missing resources |
| State lost between sessions | Ephemeral Cloud Shell, local state file | Cleaned orphaned resources with the Azure CLI; remote state backend is next (see ADR 0001) |
| `invalid value for name (cannot begin with sg-)` on security group | AWS reserves the `sg-` prefix for security group IDs; `terraform validate` checks syntax, not provider naming rules | Renamed to `<name>-ssh-sg`; caught on first real apply, which is why deployment testing matters beyond CI |

## Roadmap

- [x] Remote state for AWS (S3 with versioning and native locking)
- [ ] Remote state for Azure
- [ ] Plan on pull request using GitHub OIDC
- [ ] Private subnet + NAT gateway in AWS
- [ ] Datadog agent installed by cloud-init
- [ ] Azure Key Vault with a private endpoint
- [ ] | New disk monitor alerted immediately while Datadog's built-in disk monitor stayed OK | Snap packages mount as read-only squashfs loop devices that always report 100% full; the custom query watched every device | Excluded `device:/dev/loop*` in the query and applied it as an in-place change (same monitor ID and history) |
