#!/usr/bin/env bash
set -euo pipefail

ENV_FILE=${1:-vm.env}
source "$ENV_FILE"

VM_NAME=${VM_NAME:?Set VM_NAME in the environment file}

cd -- "$(dirname -- "$0")/.."
: "${GCP_PROJECT_ID:?Set GCP_PROJECT_ID}"
: "${GCP_ZONE:?Set GCP_ZONE}"
: "${GCP_SUBNET:?Set GCP_SUBNET to an existing subnet in the VM region}"
vm_name="${GCP_VM_NAME:-chesslab}"
region="${GCP_ZONE%-*}"
address_name="${vm_name}-address"

if gcloud compute instances describe "$vm_name" --project "$GCP_PROJECT_ID" --zone "$GCP_ZONE" >/dev/null 2>&1; then
  echo "VM $vm_name already exists in $GCP_ZONE."
  exit 0
fi

if ! gcloud compute addresses describe "$address_name" --project "$GCP_PROJECT_ID" --region "$region" >/dev/null 2>&1; then
  gcloud compute addresses create "$address_name" --project "$GCP_PROJECT_ID" --region "$region" --quiet
fi

startup_script=$(mktemp)
trap 'rm -f "$startup_script"' EXIT
cat infra/vm-bootstrap.sh > "$startup_script"
printf '\ntouch /var/lib/chesslab/bootstrap-complete\n' >> "$startup_script"

# Create VM
gcloud compute instances create "$VM_NAME" \
  --zone="$ZONE" \
  --machine-type="$MACHINE_TYPE" \
  --image-family="$IMAGE_FAMILY" \
  --image-project="$IMAGE_PROJECT" \
  --boot-disk-size="${DISK_SIZE}GB" \
  --boot-disk-type=pd-balanced \
  --tags=http-server,https-server \
  --subnet "$GCP_SUBNET" \
  --address "$address_name" \
  --metadata-from-file "startup-script=$startup_script" --quiet

gcloud compute addresses describe "$address_name" --project "$GCP_PROJECT_ID" --region "$region" \
  --format='value(address)'

echo "Create complete!"
