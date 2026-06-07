#!/usr/bin/env bash
set -euo pipefail

if ! command -v terraform >/dev/null 2>&1; then
  echo "terraform is not installed; skipping terraform fmt/validate." >&2
  exit 0
fi

terraform fmt -check -recursive
terraform init -backend=false
terraform validate
