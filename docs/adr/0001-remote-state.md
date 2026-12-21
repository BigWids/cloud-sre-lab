# ADR 0001: Store Terraform state remotely with locking

- **Status:** Accepted
- **Date:** 2026-12

## Context

Terraform state maps code to real resources and can contain secrets. Local state is lost with the laptop, can't be shared, and allows two applies to run at once.

## Decision

Each environment keeps its own state in its own cloud:

- **Azure:** a storage account container (`azurerm` backend), which locks with blob leases.
- **AWS:** an S3 bucket with versioning and encryption (`s3` backend) and S3-native locking (`use_lockfile = true`).

Backend settings live in a git-ignored `backend.hcl`, so account names stay out of the repo. Each environment has a separate state key, so a mistake in one can't touch another.

## Consequences

- State survives machine loss, and bucket versioning allows rollback.
- Two concurrent applies are blocked by the lock.
- One-time setup is needed: create the storage account or bucket first, then `terraform init -backend-config=backend.hcl -migrate-state`.
- Access to the state bucket must be restricted, because it can hold sensitive values.

## Alternatives considered

- **Terraform Cloud:** handles state and runs, but adds another platform for a small lab.
- **Local state:** fine for a first experiment, but unsafe for anything shared.
