# Engineering Workflow

## Local Setup

```bash
scripts/setup-local.sh
```

Manual equivalent:

```bash
test -f terraform.tfvars || cp terraform.tfvars.example terraform.tfvars
terraform init -backend=false
```

Review `terraform.tfvars` before planning or deployment.

## Checks

```bash
scripts/verify.sh
```

This runs Terraform formatting and validation. It does not create AWS resources.

## Deployment Safety

- Do not run `terraform apply`, `terraform destroy`, AWS CLI mutations, secret
  writes, Cognito user creation, ECS updates, S3 uploads, or CloudFront
  invalidations without explicit approval.
- Do not configure infrastructure for real PHI until compliance scope, vendor
  review, audit logging, retention, deletion, and incident-response requirements
  are explicit.
- Do not commit `terraform.tfvars`, `backend.tf`, local state, plan files, or
  account-specific outputs.
- Use Terraform outputs to configure GitHub repository variables.
- Do not put long-lived AWS access keys in GitHub.
- AI-agent specific workflow notes live in
  [codex/ENGINEERING_DELIVERY_WORKFLOW.md](codex/ENGINEERING_DELIVERY_WORKFLOW.md).
