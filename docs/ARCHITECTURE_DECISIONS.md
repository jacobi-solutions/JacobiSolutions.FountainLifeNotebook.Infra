# Infra Architecture Decisions

This file records high-level infrastructure decisions visible in Terraform and
the deployment runbook.

## AWS Foundation For The Deployed Demo

- Decision: Terraform provisions ECS Fargate, ECR, S3, CloudFront, Cognito,
  Secrets Manager, Bedrock Knowledge Bases, and OpenSearch Serverless.
- Why we chose it: this gives the interview project a realistic cloud deployment
  path without turning the app into a custom platform.
- Tradeoffs considered: AWS setup is heavier than local development and requires
  explicit operator approval before mutations.
- Evidence/source: `main.tf`, `bedrock_knowledge_base.tf`, `variables.tf`, and
  `docs/aws-deployment-runbook.md`.

## Shared README Shape

- Decision: each repo uses the same README structure with one compact milestone
  branch table.
- Why we chose it: interview reviewers get consistent navigation while still
  seeing how the project evolved.
- Tradeoffs considered: infra starts at Milestone 02, so earlier milestone rows
  point to backend/frontend only.
- Evidence/source: `README.md` and the `milestone/*` branches.

## Setup Script Does Not Create AWS Resources

- Decision: `scripts/setup-local.sh` prepares local Terraform files and runs
  `terraform init -backend=false` only when Terraform is installed.
- Why we chose it: reviewers can validate the repo locally without accidentally
  mutating AWS.
- Tradeoffs considered: real planning and deployment still require explicit
  credentials, review, and approval.
- Evidence/source: `README.md`, `scripts/setup-local.sh`, `scripts/verify.sh`,
  and `terraform.tfvars.example`.

## MongoDB Atlas First

- Decision: Terraform stores the MongoDB Atlas URI in Secrets Manager but does
  not create the database.
- Why we chose it: Atlas is the fastest database path documented for this
  deployment milestone.
- Tradeoffs considered: database ownership is split between AWS infrastructure
  and Atlas.
- Evidence/source: `main.tf`, `variables.tf`, `outputs.tf`, and
  `docs/aws-deployment-runbook.md`.

## GitHub OIDC Instead Of Long-Lived AWS Keys

- Decision: Terraform creates a GitHub Actions deploy role for OIDC-based
  deployments.
- Why we chose it: deployments should assume an AWS role instead of storing
  static AWS access keys in GitHub.
- Tradeoffs considered: repository variables must be configured from Terraform
  outputs before deploy workflows can run.
- Evidence/source: `main.tf`, `outputs.tf`, and
  `docs/aws-deployment-runbook.md`.

## Bootstrap Backend Desired Count

- Decision: the first apply uses a bootstrap backend image tag and desired count
  `0`.
- Why we chose it: ECS should not try to run a backend image before the first
  deploy workflow pushes one to ECR.
- Tradeoffs considered: the first deploy requires Terraform plus a backend
  deploy workflow before the API is live.
- Evidence/source: `variables.tf`, `README.md`, and
  `docs/aws-deployment-runbook.md`.

## Shared Bedrock Knowledge Base With Metadata Filters

- Decision: the Bedrock milestone uses one shared Knowledge Base/index for the
  deployment, with backend membership checks and Bedrock metadata filters for
  notebook isolation.
- Why we chose it: it keeps the deployed retrieval path compact while preserving
  notebook/user boundaries.
- Tradeoffs considered: per-notebook Knowledge Bases would make isolation more
  physical but add infrastructure sprawl and operational overhead.
- Evidence/source: `bedrock_knowledge_base.tf`,
  `docs/aws-deployment-runbook.md`, and the backend notebook/document modules.

## Cognito Admin Invites Without Custom Email Infrastructure

- Decision: the deployed backend task role can call Cognito `AdminCreateUser`
  for notebook invitations.
- Why we chose it: the milestone can support admin-style invited users and
  workspace membership without adding SES, custom email templates, or a separate
  invite-link service.
- Tradeoffs considered: Cognito's temporary-password email is generic. A
  polished product invite flow would need custom email, link state, and
  acceptance tracking later.
- Evidence/source: `main.tf`, `outputs.tf`, and
  `docs/aws-deployment-runbook.md`.
