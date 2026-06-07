# Engineering Delivery Workflow (Fountain Life Notebook Infra)

Central policy:

- Read `/Users/shanedrye/jacobi/codex/ENGINEERING_DELIVERY_WORKFLOW.md` first.
- Read `/Users/shanedrye/jacobi/Ramin/codex/ENGINEERING_DELIVERY_WORKFLOW.md` second.
- This file is the repo-specific infra overlay for Fountain Life Notebook.

## Repo Scope

Repository root:

- `/Users/shanedrye/jacobi/Ramin/JacobiSolutions.FountainLifeNotebook.Infra`

Key areas:

- `*.tf` for AWS infrastructure definitions.
- `docs/` for deployment and operations runbooks.
- `.github/workflows/` for Terraform validation only unless deploy approval is explicit.

## Default Fast Loop

Run from this repo root:

```bash
scripts/verify.sh
```

The script runs Terraform formatting and validation when Terraform is installed. It exits cleanly with a message when Terraform is not installed locally.

## Deployment Safety

- Do not run `terraform apply`, `terraform destroy`, AWS CLI mutations, secret writes, Cognito user creation, ECS updates, S3 uploads, or CloudFront invalidations without explicit user approval.
- Terraform plans are acceptable for review after AWS credentials are configured, but they still require care because they inspect account state.
- Never commit `terraform.tfvars`, `backend.tf`, `.terraform.lock.hcl` changes created from an account-specific initialization unless Shane explicitly asks.
- Keep MongoDB Atlas connection strings in Secrets Manager values, not Terraform variables or GitHub repository secrets. Bedrock is invoked through the ECS task role and does not need an app API key.

## Required GitHub Outputs

After an approved Terraform apply, copy these outputs into GitHub repository variables:

- `github_backend_repository_variables`
- `github_frontend_repository_variables`

GitHub Actions uses OIDC through the Terraform-created deploy role; long-lived AWS keys are not expected.
