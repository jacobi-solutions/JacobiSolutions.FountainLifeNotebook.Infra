# AWS Deployment Runbook

## Milestone 02 Target

The first deploy should prove the real AWS path without adding more product features:

- Backend Docker image built by GitHub Actions and stored in ECR.
- Backend API served by ECS Fargate.
- Frontend static build stored in S3 and served by CloudFront.
- CloudFront proxies `/api/*` to the backend ALB, so the browser uses one HTTPS origin.
- Cognito provides deployed login with admin-created demo users.
- MongoDB Atlas stores app data.
- Secrets Manager stores the MongoDB Atlas URI consumed by ECS.
- The ECS task role invokes Amazon Bedrock; no LLM API key is stored.

## Bootstrap

1. Create or select the AWS account.
2. Install Terraform locally.
3. Configure AWS credentials for the selected account.
4. Copy `terraform.tfvars.example` to `terraform.tfvars`.
5. Set `cognito_domain_prefix` to a globally unique value.
6. Run:

   ```bash
   terraform init
   terraform plan
   ```

7. Review the plan before approving:

   ```bash
   terraform apply
   ```

8. Populate the MongoDB secret in Secrets Manager:

   ```bash
   aws secretsmanager put-secret-value \
     --secret-id "$(terraform output -raw mongodb_secret_name)" \
     --secret-string "mongodb+srv://..."
   ```
9. Enable Bedrock model access for the configured `bedrock_model_id` in the selected AWS region.

## GitHub Repository Variables

Backend repo: `jacobi-solutions/JacobiSolutions.FountainLifeNotebook.Backend`

Use:

```bash
terraform output github_backend_repository_variables
```

Frontend repo: `jacobi-solutions/jacobi-solutions.fountain-life-notebook.frontend`

Use:

```bash
terraform output github_frontend_repository_variables
```

Do not put AWS access keys in GitHub. The workflows assume `AWS_ROLE_TO_ASSUME` points to the Terraform-created OIDC role.

## Demo User Creation

Public self-registration is intentionally disabled. Create users manually:

```bash
aws cognito-idp admin-create-user \
  --user-pool-id "$(terraform output -raw cognito_user_pool_id)" \
  --username "demo@example.com" \
  --user-attributes Name=email,Value="demo@example.com" Name=email_verified,Value=true
```

The user will receive a temporary password flow unless message delivery is suppressed and a separate password process is used.

## Expected Deploy Order

1. Terraform apply creates empty infrastructure.
2. Populate the MongoDB Secrets Manager value.
3. Enable Bedrock model access.
4. Run backend `Deploy Backend` workflow. This pushes the first real image and scales ECS up.
5. Set `backend_desired_count = 1` in `terraform.tfvars` for later Terraform applies.
6. Run frontend `Deploy Static Site` workflow.
7. Open `terraform output -raw frontend_url`.
8. Sign in with a Cognito demo user.
9. Upload a small PDF and ask a grounded notebook question.

## Deferred Hardening

- Move ECS tasks into private subnets with NAT or VPC endpoints.
- Add custom domains, ACM certificates, and Route 53.
- Enable HTTPS from CloudFront to the backend origin after custom API domain and ACM are in place.
- Add WAF for CloudFront.
- Add backup and retention policies once PHI requirements are clear.
- Add DocumentDB only if Atlas is no longer acceptable.
- Add background workers, SQS, vector search, and cache only when product load requires them.
