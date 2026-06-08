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
- Bedrock Knowledge Bases performs deployed document retrieval with Bedrock-managed chunking and embeddings.
- OpenSearch Serverless stores the Bedrock Knowledge Base vectors.
- The ECS task role invokes Amazon Bedrock and Knowledge Base APIs; no LLM API key is stored.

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
9. Enable Bedrock model access for the configured `bedrock_model_id` and `bedrock_embedding_model_id` in the selected AWS region.
10. Create the OpenSearch Serverless vector index before the Knowledge Base can finish creation. With the current AWS provider lock, Terraform creates the collection and policies but does not create the index. If the first `terraform apply` fails while creating `aws_bedrockagent_knowledge_base.documents` because the index is missing, create the index and rerun `terraform apply`.

The index must use:
   - Index name: `bedrock_knowledge_base_vector_index_name`
   - Vector field: `bedrock-knowledge-base-vector`
   - Text field: `AMAZON_BEDROCK_TEXT_CHUNK`
   - Metadata field: `AMAZON_BEDROCK_METADATA`
   - Dimension matching `bedrock_embedding_model_id`, 1024 for `amazon.titan-embed-text-v2:0`

Example signed index request, run by the same principal that applied Terraform and is included in the OpenSearch Serverless data access policy:

```bash
export AWS_REGION="us-east-1"
export COLLECTION_ENDPOINT="$(terraform output -raw bedrock_knowledge_base_opensearch_collection_endpoint)"
export INDEX_NAME="$(terraform output -raw bedrock_knowledge_base_vector_index_name)"

curl --fail --request PUT "${COLLECTION_ENDPOINT}/${INDEX_NAME}" \
  --aws-sigv4 "aws:amz:${AWS_REGION}:aoss" \
  --user "${AWS_ACCESS_KEY_ID}:${AWS_SECRET_ACCESS_KEY}" \
  ${AWS_SESSION_TOKEN:+-H "x-amz-security-token: ${AWS_SESSION_TOKEN}"} \
  --header "content-type: application/json" \
  --data '{
    "settings": {
      "index": {
        "knn": true,
        "knn.algo_param.ef_search": 100
      }
    },
    "mappings": {
      "properties": {
        "bedrock-knowledge-base-vector": {
          "type": "knn_vector",
          "dimension": 1024,
          "method": {
            "name": "hnsw",
            "engine": "faiss",
            "space_type": "l2",
            "parameters": {
              "ef_construction": 100,
              "m": 16
            }
          }
        },
        "AMAZON_BEDROCK_TEXT_CHUNK": {
          "type": "text"
        },
        "AMAZON_BEDROCK_METADATA": {
          "type": "text",
          "index": false
        }
      }
    }
  }'
```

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

## Uptime Monitoring

AWS-native uptime monitoring is optional and off by default. To enable it, set
these values in `terraform.tfvars`:

```hcl
monitoring_enabled = true
monitoring_notification_emails = [
  "alerts@example.com"
]
monitoring_alertcheck_allowed_emails = [
  "alerts@example.com"
]
```

Then run `terraform plan` and, after explicit approval, `terraform apply`.
Terraform creates:

- An SNS email alert topic in `us-east-1`.
- Email subscriptions for the configured addresses.
- Route 53 HTTPS health checks for `/` and `/api/health` through CloudFront.
- CloudWatch alarms for the Route 53 health checks.
- A CloudWatch alarm for unhealthy backend ALB targets.
- ECS task configuration and permission for the backend alertcheck endpoint to
  publish test alerts to the SNS topic. Only authenticated users whose email is
  in `monitoring_alertcheck_allowed_emails` can trigger this endpoint. If that
  list is empty, Terraform defaults it to `monitoring_notification_emails`.

Each email recipient must confirm the SNS subscription email before alerts are
delivered. To turn monitoring off, set `monitoring_enabled = false` and apply
Terraform again.

After the backend is deployed with the monitoring environment variables, trigger
a test alert with an authenticated Cognito bearer token:

```bash
curl \
  --header "Authorization: Bearer ${COGNITO_ID_TOKEN}" \
  "$(terraform output -raw frontend_url)/api/alertcheck"
```

## Expected Deploy Order

1. Terraform apply creates empty infrastructure.
2. Populate the MongoDB Secrets Manager value.
3. Enable Bedrock model access.
4. Run backend `Deploy Backend` workflow. This pushes the first real image and scales ECS up.
5. Set `backend_desired_count = 1` in `terraform.tfvars` for later Terraform applies.
6. Run frontend `Deploy Static Site` workflow.
7. Open `terraform output -raw frontend_url`.
8. Sign in with a Cognito demo user.
9. Create a notebook, upload a small PDF, and ask a grounded notebook question. The backend should store the uploaded document under the notebook-specific S3 prefix and ingest it into the Bedrock Knowledge Base with notebook metadata.
10. From a notebook where the signed-in user is `owner`, use Add user to invite a demo user by email. The backend calls Cognito `AdminCreateUser`; Cognito sends its default temporary-password invitation email. Existing Cognito users are simply added to the notebook membership list.

After step 4, GitHub Actions owns live ECS task definition revisions. Terraform
keeps the initial task definition and service definition, but the ECS service
ignores `task_definition` drift so future applies do not roll the backend back
to the bootstrap image. If Terraform changes backend container environment or
secret wiring, rerun the backend deploy workflow after apply so the deployed
task definition includes the new configuration.

The first KB milestone uses one shared Knowledge Base/index for the deployment. Notebook isolation is enforced by backend membership authorization followed by Bedrock metadata filters on every `RetrieveAndGenerate` request: `notebookId` and optional selected `documentId` values. Do not add alternate retrieval paths that skip the membership check or those filters.

## Deferred Hardening

- Move ECS tasks into private subnets with NAT or VPC endpoints.
- Add custom domains, ACM certificates, and Route 53.
- Enable HTTPS from CloudFront to the backend origin after custom API domain and ACM are in place.
- Replace the demo OpenSearch Serverless public collection endpoint with VPC endpoint access before real clinical or patient data use.
- Add WAF for CloudFront.
- Add backup and retention policies once PHI requirements are clear.
- Add DocumentDB only if Atlas is no longer acceptable.
- Add background workers, SQS, and cache only when product load requires them.
