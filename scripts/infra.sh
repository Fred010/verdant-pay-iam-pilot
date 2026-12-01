#!/usr/bin/env bash
set -euo pipefail

LOCATION="southafricanorth"
RG_SHARED="rg-vp-shared"
RG_WEB="rg-vp-web"
RG_DB="rg-vp-db"
VNET_NAME="vnet-vp-core"

echo "=== [1/3] Creating Isolated Resource Groups in $LOCATION ==="
az group create --name "$RG_SHARED" --location "$LOCATION" --tags Project=VerdantPay Tier=Shared -o none
az group create --name "$RG_WEB" --location "$LOCATION" --tags Project=VerdantPay Tier=Web -o none
az group create --name "$RG_DB" --location "$LOCATION" --tags Project=VerdantPay Tier=DB -o none

echo "=== [2/3] Creating Core Virtual Network and Web Subnet ==="
az network vnet create \
  --resource-group "$RG_SHARED" \
  --name "$VNET_NAME" \
  --address-prefix 10.0.0.0/16 \
  --subnet-name snet-web \
  --subnet-prefix 10.0.1.0/24 \
  -o none

echo "=== [3/3] Creating Isolated Database Subnet ==="
az network vnet subnet create \
  --resource-group "$RG_SHARED" \
  --vnet-name "$VNET_NAME" \
  --name snet-db \
  --address-prefix 10.0.2.0/24 \
  -o none

echo "SUCCESS: Infrastructure foundation created cleanly in $LOCATION."
