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

## Roadmap

- [ ] Remote state for both clouds
- [ ] Plan on pull request using GitHub OIDC
- [ ] Private subnet + NAT gateway in AWS
- [ ] Datadog agent installed by cloud-init
- [ ] Azure Key Vault with a private endpoint
