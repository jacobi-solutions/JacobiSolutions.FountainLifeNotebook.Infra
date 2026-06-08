#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

if [ ! -f terraform.tfvars ]; then
  if [ ! -f terraform.tfvars.example ]; then
    echo "terraform.tfvars.example not found." >&2
    exit 1
  fi
  cp terraform.tfvars.example terraform.tfvars
  echo "Created terraform.tfvars from terraform.tfvars.example."
else
  echo "Keeping existing terraform.tfvars."
fi

if command -v terraform >/dev/null 2>&1; then
  terraform init -backend=false
else
  echo "Terraform is not installed; skipping terraform init."
fi

cat <<'EOF'

Infra local setup complete.

Review terraform.tfvars before planning or deployment.

Validate locally:
  scripts/verify.sh
EOF
