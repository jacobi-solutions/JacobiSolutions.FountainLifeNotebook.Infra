# Scale Roadmap

## Deferred From Milestone 02

Milestone 02 is an AWS-ready foundation, not a scale rebuild. These items are intentionally deferred:

- SQS-backed ingestion workers.
- Redis or application caching.
- Dedicated vector database.
- DocumentDB migration.
- Custom domain and WAF.
- Multi-environment Terraform orchestration.
- Full audit, retention, and compliance automation.

## When To Add Each Piece

Add SQS and a worker service when document upload or extraction latency becomes unacceptable for synchronous requests.

Add vector search when keyword/token retrieval produces poor answers or document libraries become large enough that in-memory scoring becomes expensive.

Add Redis only when a measured hot path needs shared cache or rate-limit state. Do not add it for session state; Cognito and JWT validation do not require it.

Consider DocumentDB only if AWS-native database ownership becomes more important than Atlas speed and operational familiarity.

Add private subnets with NAT or VPC endpoints before handling sensitive production traffic.

Add custom domains, ACM, Route 53, and WAF before a polished external demo or production pilot.
