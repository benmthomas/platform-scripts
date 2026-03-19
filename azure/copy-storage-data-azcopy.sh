#!/bin/bash
# Script to copy blob data using AzCopy (faster and more efficient)
# Run this after creating the containers with Terraform
# Requires AzCopy to be installed: https://learn.microsoft.com/en-us/azure/storage/common/storage-use-azcopy-v10

set -e

SOURCE_ACCOUNT=""
SOURCE_SUBSCRIPTION=""
DEST_ACCOUNT=""
DEST_SUBSCRIPTION=""

CONTAINERS=(
  "lrm"
  "lrm-vm-vof"
  "seedbank"
  "tech-one-archive"
  "technologyone-20251204"
  "vhds"
)

# Check if azcopy is installed
if ! command -v azcopy &> /dev/null; then
    echo "Error: azcopy is not installed"
    echo "Install from: https://learn.microsoft.com/en-us/azure/storage/common/storage-use-azcopy-v10"
    exit 1
fi

echo "Starting AzCopy blob copy operation..."
echo "Source: $SOURCE_ACCOUNT (subscription: $SOURCE_SUBSCRIPTION)"
echo "Destination: $DEST_ACCOUNT (subscription: $DEST_SUBSCRIPTION)"
echo ""

# Get storage account keys
echo "Getting source storage account key..."
SOURCE_KEY=$(az storage account keys list \
  --account-name "$SOURCE_ACCOUNT" \
  --subscription "$SOURCE_SUBSCRIPTION" \
  --query "[0].value" -o tsv)

echo "Getting destination storage account key..."
DEST_KEY=$(az storage account keys list \
  --account-name "$DEST_ACCOUNT" \
  --subscription "$DEST_SUBSCRIPTION" \
  --query "[0].value" -o tsv)

# Copy each container using AzCopy with SAS tokens
for CONTAINER in "${CONTAINERS[@]}"; do
  echo ""
  echo "=========================================="
  echo "Copying container: $CONTAINER"
  echo "=========================================="
  
  # Generate SAS tokens (valid for 24 hours)
  EXPIRY=$(date -u -d "24 hours" '+%Y-%m-%dT%H:%MZ')
  
  SOURCE_SAS=$(az storage container generate-sas \
    --account-name "$SOURCE_ACCOUNT" \
    --account-key "$SOURCE_KEY" \
    --name "$CONTAINER" \
    --permissions rl \
    --expiry "$EXPIRY" \
    -o tsv)
  
  DEST_SAS=$(az storage container generate-sas \
    --account-name "$DEST_ACCOUNT" \
    --account-key "$DEST_KEY" \
    --name "$CONTAINER" \
    --permissions rwdl \
    --expiry "$EXPIRY" \
    -o tsv)
  
  SOURCE_URL="https://${SOURCE_ACCOUNT}.blob.core.windows.net/${CONTAINER}?${SOURCE_SAS}"
  DEST_URL="https://${DEST_ACCOUNT}.blob.core.windows.net/${CONTAINER}?${DEST_SAS}"
  
  # AzCopy with recursive copy using SAS tokens
  azcopy copy \
    "${SOURCE_URL}" \
    "${DEST_URL}" \
    --recursive=true \
    --overwrite=false \
    --log-level=INFO
  
  echo "Container $CONTAINER copied successfully"
  echo ""
  echo "=========================================="
  echo "CHECKPOINT: Container $CONTAINER copied"
  echo "=========================================="
  echo "Review the copied container contents before continuing."
  echo "Source: ${SOURCE_URL}"
  echo "Destination: ${DEST_URL}"
  echo ""
  read -p "Press Enter to continue to the next container, or Ctrl+C to abort..."
  echo ""
done

echo ""
echo "=========================================="
echo "All copy operations completed!"
echo "=========================================="
