# Infra Technical Debt

Known deferred work and review notes.

## Current Deployment Debt

- Local Terraform state is acceptable only for single-operator bootstrap. Team
  use should move to S3 state with DynamoDB locking.
- The OpenSearch Serverless vector index has a manual bootstrap step documented
  in [aws-deployment-runbook.md](aws-deployment-runbook.md).
- CloudFront-to-ALB origin traffic is HTTP until custom API domains and ACM are
  added.
- Demo OpenSearch Serverless endpoint reachability should be replaced with VPC
  endpoint access before sensitive production data.
- Terraform creates a Secrets Manager placeholder for MongoDB Atlas but does not
  create Atlas itself.
- Custom domains, ACM certificates, Route 53, WAF, backup policy, and retention
  policy are deferred.
- Cognito invite email is the default temporary-password flow. Custom invitation
  emails, magic links, invite-state tracking, and role-specific onboarding are
  deferred.

## Scale And Operations Debt

- Queue-backed worker infrastructure is deferred until document ingestion,
  generated reports, audio transcription, or Bedrock sync latency requires it.
- Cost and usage controls are not yet defined for uploads, storage, embeddings,
  LLM calls, transcription, and generated reports.
- Observability should expand around ingestion, retrieval, Bedrock Knowledge Base
  sync, API latency, error rates, and clinician review queues.
- Object lifecycle and backup policies need to cover raw uploads, extracted text,
  embeddings, audio, transcripts, generated reports, and logs.

## Compliance And Data Protection Debt

- Compliance scope is not decided. Before real patient data, determine whether
  HIPAA, business associate obligations, FTC health-app breach rules, state
  privacy laws, SOC 2, or other frameworks are in scope.
- Vendor inventory, BAA decisions, data-processing agreements, and subprocessor
  tracking are not complete.
- Audit-log storage, retention, tamper-resistance, and access-review evidence
  need to be designed.
- Incident response, breach-notification analysis, evidence preservation, and
  post-incident review workflows need to be documented.
- SOC 2 evidence readiness is deferred: access reviews, change management,
  vulnerability management, incident response, vendor management, backup and
  recovery, risk assessment, and policy acknowledgements.
