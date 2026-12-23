#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "$0")/.."
: "${GCP_PROJECT_ID:?Set GCP_PROJECT_ID}"
vm_name="${GCP_VM_NAME:-chesslab}"
environment="${1:?Usage: deploy-to-vm.sh staging|production IMAGE|rollback}"
image="${2:?Supply an image digest or rollback}"
[[ $environment == staging || $environment == production ]] || { echo "Invalid environment" >&2; exit 1; }
[[ $image == rollback || $image =~ ^ghcr\.io/cam-codes/chesslab@sha256:[0-9a-f]{64}$ ]] || {
  echo "Expected a ChessLab image digest or rollback" >&2
  exit 1
}

cloud_args=(--project "$GCP_PROJECT_ID" --zone us-central1-a --quiet)
remote_dir="/tmp/chesslab-${GITHUB_RUN_ID:-local-$$}-${GITHUB_RUN_ATTEMPT:-1}-$environment"

gcloud compute ssh "$vm_name" "${cloud_args[@]}" --command \
  'timeout 600 sh -c "until test -f /var/lib/chesslab/bootstrap-complete; do sleep 5; done"'
gcloud compute ssh "$vm_name" "${cloud_args[@]}" --command "mkdir -p '$remote_dir'"
gcloud compute scp infra/compose.yaml infra/deploy.sh "$vm_name:$remote_dir/" "${cloud_args[@]}"
gcloud compute ssh "$vm_name" "${cloud_args[@]}" --command \
  "sudo install -m 644 '$remote_dir/compose.yaml' '/opt/chesslab/$environment/compose.yaml' && \
   sudo install -m 755 '$remote_dir/deploy.sh' '/opt/chesslab/$environment/deploy.sh' && \
   sudo /opt/chesslab/$environment/deploy.sh $environment '$image' && \
   rm -f '$remote_dir/compose.yaml' '$remote_dir/deploy.sh' && rmdir '$remote_dir'"
