# Fountain Life Notebook Infra

## Project Summary / Repo Layout

Fountain Life Notebook is an interview project split across three repositories:
a NestJS backend API, a React Router frontend, and Terraform infrastructure for
the AWS deployment path. The milestone branches preserve the build-out history.

This infra repo provides the Terraform foundation for the AWS deployment path.
It is not needed to run the app locally; local development uses the sibling
backend and frontend repos:

```text
FountainLifeNotebook/
  JacobiSolutions.FountainLifeNotebook.Backend/
  jacobi-solutions.fountain-life-notebook.frontend/
  JacobiSolutions.FountainLifeNotebook.Infra/
```

## Project Map / Milestone Summary

| Milestone | Major idea | Backend | Frontend | Infra |
| --- | --- | --- | --- | --- |
| 00 Starter Stack | App shells, local defaults, repo boundaries. | [backend](https://github.com/jacobi-solutions/JacobiSolutions.FountainLifeNotebook.Backend/tree/milestone%2F00-starter-stack) | [frontend](https://github.com/jacobi-solutions/jacobi-solutions.fountain-life-notebook.frontend/tree/milestone%2F00-starter-stack) | starts in Milestone 2 |
| 01 Core Notebook | Local notebook workflow, documents, notebooks, generated contracts, local auth. | [backend](https://github.com/jacobi-solutions/JacobiSolutions.FountainLifeNotebook.Backend/tree/milestone%2F01-core-notebook) | [frontend](https://github.com/jacobi-solutions/jacobi-solutions.fountain-life-notebook.frontend/tree/milestone%2F01-core-notebook) | starts in Milestone 2 |
| 02 AWS Ready Foundation | Cognito, S3/CloudFront, ECS, Secrets Manager, deployment variables. Infra starts here. | [backend](https://github.com/jacobi-solutions/JacobiSolutions.FountainLifeNotebook.Backend/tree/milestone%2F02-aws-ready-foundation) | [frontend](https://github.com/jacobi-solutions/jacobi-solutions.fountain-life-notebook.frontend/tree/milestone%2F02-aws-ready-foundation) | [infra](https://github.com/jacobi-solutions/JacobiSolutions.FountainLifeNotebook.Infra/tree/milestone%2F02-aws-ready-foundation) |
| 03 Bedrock KB Notebooks | Bedrock Knowledge Bases, notebook retrieval, notebook/user isolation. | [backend](https://github.com/jacobi-solutions/JacobiSolutions.FountainLifeNotebook.Backend/tree/milestone%2F03-bedrock-kb-notebooks) | [frontend](https://github.com/jacobi-solutions/jacobi-solutions.fountain-life-notebook.frontend/tree/milestone%2F03-bedrock-kb-notebooks) | [infra](https://github.com/jacobi-solutions/JacobiSolutions.FountainLifeNotebook.Infra/tree/milestone%2F03-bedrock-kb-notebooks) |

Do not run `terraform apply`, `terraform destroy`, AWS CLI mutations, secret
writes, Cognito user creation, ECS updates, S3 uploads, or CloudFront
invalidations without explicit approval.

## At A Glance

- Purpose: Terraform foundation for the AWS deployment path.
- Running app: current demo deployment at
  [https://d10nrh49pw7gmt.cloudfront.net](https://d10nrh49pw7gmt.cloudfront.net)
- Fast-track setup: `scripts/setup-local.sh`.
- Local validation: `scripts/verify.sh`.
- Main review areas: `main.tf`, `bedrock_knowledge_base.tf`, `variables.tf`,
  and `outputs.tf`.
- More detail: [resources](#details-what-terraform-creates),
  [validation](#details-validate-locally),
  [deploy configuration](#details-configure-for-a-deploy),
  [deploy sequence](#details-deploy-sequence),
  [state and secrets](#details-state-and-secrets),
  [supporting docs](#details-supporting-docs).

## Interview Review Path

For a quick infrastructure review:

1. Read the resource summary below.
2. Skim `main.tf`, `bedrock_knowledge_base.tf`, `variables.tf`, and
   `outputs.tf`.
3. Run `scripts/verify.sh` to validate Terraform locally.
4. Read [docs/aws-deployment-runbook.md](docs/aws-deployment-runbook.md) only if
   you want the full deploy sequence.

## Details: What Terraform Creates

- VPC networking for a demo deployment
- ECR repository for the backend image
- ECS Fargate backend service behind an Application Load Balancer
- Private S3 bucket and CloudFront distribution for the frontend
- CloudFront `/api/*` routing to the backend
- Cognito user pool and hosted UI
- S3 document bucket
- Secrets Manager placeholder for the MongoDB Atlas URI
- Bedrock Knowledge Base with OpenSearch Serverless vector storage
- GitHub Actions deploy role through OIDC

It does not create MongoDB Atlas, the first backend image, frontend build
artifacts, GitHub repository variables, demo users, custom domains, ACM
certificates, Route 53 records, or WAF.

## Details: Validate Locally

Prerequisite:

- Terraform 1.7 or newer

```bash
scripts/verify.sh
```

This runs `terraform fmt -check -recursive`, `terraform init -backend=false`,
and `terraform validate`. It does not create AWS resources.

If Terraform is not installed, the script exits cleanly with a message.

## Details: Configure For A Deploy

Fast-track local setup:

```bash
scripts/setup-local.sh
```

That creates `terraform.tfvars` from `terraform.tfvars.example` if needed and
runs `terraform init -backend=false` when Terraform is installed. It does not
create AWS resources.

Manual equivalent:

```bash
test -f terraform.tfvars || cp terraform.tfvars.example terraform.tfvars
terraform init -backend=false
```

Edit the Cognito domain prefix and any environment-specific values:

```hcl
aws_region            = "us-east-1"
environment           = "demo"
cognito_domain_prefix = "fountain-life-notebook-demo-your-unique-suffix"
```

The first apply intentionally uses:

```text
backend_image_tag=bootstrap
backend_desired_count=0
```

That avoids ECS trying to pull an image before the backend deploy workflow has
pushed one to ECR.

## Details: Deploy Sequence

Full details are in [docs/aws-deployment-runbook.md](docs/aws-deployment-runbook.md).
The short version is:

1. Run `terraform init` and `terraform plan`.
2. After explicit approval, run `terraform apply`.
3. Store the MongoDB Atlas URI in the Terraform-created Secrets Manager secret.
4. Enable Bedrock model access in the selected region.
5. Create the OpenSearch Serverless vector index with the bootstrap step
   documented in the runbook.
6. Copy `terraform output github_backend_repository_variables` into the backend
   repo variables.
7. Copy `terraform output github_frontend_repository_variables` into the
   frontend repo variables.
8. Run the backend `Deploy Backend` workflow.
9. Set `backend_desired_count = 1` in `terraform.tfvars`.
10. Run the frontend `Deploy Static Site` workflow.
11. Create Cognito demo users manually.

After the first backend deploy, GitHub Actions owns live ECS task definition
revisions. Terraform still defines the initial task definition and service, but
the ECS service ignores `task_definition` drift so a later `terraform apply`
does not roll the service back to the bootstrap image. If backend environment
variables change in Terraform, run the backend deploy workflow again so the
rendered task definition picks up the new configuration.

## Details: Key Outputs

```bash
terraform output -raw frontend_url
terraform output github_backend_repository_variables
terraform output github_frontend_repository_variables
terraform output -raw mongodb_secret_name
```

The current demo frontend URL is
[https://d10nrh49pw7gmt.cloudfront.net](https://d10nrh49pw7gmt.cloudfront.net).
For a live environment, `terraform output -raw frontend_url` is the source of
truth.

GitHub deploys use OIDC. Do not store long-lived AWS access keys in GitHub.

## Details: State And Secrets

Never commit:

- `terraform.tfvars`
- `backend.tf`
- local `terraform.tfstate` files
- plan files
- account-specific outputs
- MongoDB or AWS secrets

Local state is acceptable for a single-operator bootstrap. Before team use, copy
[backend.tf.example](backend.tf.example) to `backend.tf`, fill in the S3 state
bucket and DynamoDB lock table, and reinitialize Terraform.

## Details: Security Notes

- MongoDB Atlas is the current database path; DocumentDB is deferred.
- Bedrock is invoked through the ECS task role. No app-level LLM API key is
  needed.
- CloudFront serves the frontend and proxies `/api/*` to the backend.
- CloudFront-to-ALB origin traffic is still HTTP until custom API domains and
  ACM are added.
- The demo OpenSearch Serverless collection allows public endpoint reachability
  and relies on IAM/data access policy authorization. Use VPC endpoint access
  before sensitive production data.

## Details: Supporting Docs

- [docs/aws-deployment-runbook.md](docs/aws-deployment-runbook.md): deploy
  sequence, Knowledge Base index bootstrap, GitHub variables, demo users, smoke
  test.
- [docs/scale-roadmap.md](docs/scale-roadmap.md): deferred scale and production
  hardening work.
- [docs/ARCHITECTURE_DECISIONS.md](docs/ARCHITECTURE_DECISIONS.md):
  infrastructure decisions and tradeoffs.
- [docs/FEATURE_IDEAS.md](docs/FEATURE_IDEAS.md): possible future work.
- [docs/TECH_DEBT.md](docs/TECH_DEBT.md): known deferred cleanup and risks.
- [CONTRIBUTING.md](CONTRIBUTING.md): engineering workflow.
