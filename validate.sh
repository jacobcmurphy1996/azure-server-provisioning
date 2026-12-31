#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
export CHECKPOINT_DISABLE=1
terraform fmt -check -recursive
terraform init -backend=false -input=false
terraform validate
terraform test
cd modules/linux_vm
terraform init -backend=false -input=false -lockfile=readonly
terraform validate
terraform test
