# Infra Feature Ideas

These are candidate follow-ups, not commitments.

- Add custom domains, ACM certificates, Route 53, and WAF for a polished public
  deployment.
- Move OpenSearch Serverless access to VPC endpoint access before sensitive
  production data.
- Move Terraform state to S3 with DynamoDB locking before team operation.
- Add backup, retention, and audit policies after production data requirements
  are clear.
- Add queues or worker infrastructure only when backend ingestion, generated
  report import, audio transcription, Bedrock sync, or retrieval latency requires
  it.
- Add vendor/subprocessor inventory support for cloud, database, object storage,
  LLM, embeddings, transcription, monitoring, analytics, email, SMS, auth, and
  support tooling.
- Add cost and usage controls for uploads, storage, embeddings, LLM calls,
  transcription, generated reports, and clinician-review queues.
- Add cache infrastructure only after a measured hot path needs shared cache or
  rate-limit state.
- Evaluate DocumentDB only if AWS-native database ownership becomes more
  important than Atlas speed and compatibility.

See [scale-roadmap.md](scale-roadmap.md) for more deferred scale work.
