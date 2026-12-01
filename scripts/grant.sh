#!/usr/bin/env bash
set -euo pipefail

RG_SHARED="rg-vp-shared"
RG_WEB="rg-vp-web"
RG_DB="rg-vp-db"
VNET_NAME="vnet-vp-core"
SUB_ID=$(az account show --query id -o tsv)

# Exact Resource IDs (Scopes) where RBAC locks will be attached
WEB_SNET_SCOPE="/subscriptions/$SUB_ID/resourceGroups/$RG_SHARED/providers/Microsoft.Network/virtualNetworks/$VNET_NAME/subnets/snet-web"
DB_SNET_SCOPE="/subscriptions/$SUB_ID/resourceGroups/$RG_SHARED/providers/Microsoft.Network/virtualNetworks/$VNET_NAME/subnets/snet-db"
WEB_RG_SCOPE="/subscriptions/$SUB_ID/resourceGroups/$RG_WEB"
DB_RG_SCOPE="/subscriptions/$SUB_ID/resourceGroups/$RG_DB"
SHARED_RG_SCOPE="/subscriptions/$SUB_ID/resourceGroups/$RG_SHARED"

# Idempotent helper: Returns existing group ID if present, otherwise creates it (D08)
ensure_group() {
  local group_name="$1"
  local desc="$2"
  local existing_id
  existing_id=$(az ad group show --group "$group_name" --query id -o tsv 2>/dev/null || true)
  if [[ -n "$existing_id" ]]; then
    echo "$existing_id"
  else
    az ad group create --display-name "$group_name" --mail-nickname "$group_name" --description "$desc" --query id -o tsv
  fi
}

echo "=== [1/2] Ensuring Entra ID Security Groups Exist (D06) ==="
WEB_ADMINS_ID=$(ensure_group "vp-WebAdmins" "Permanent Web Tier Engineers")
DB_ADMINS_ID=$(ensure_group "vp-DBAdmins" "Permanent Database Tier Engineers")
WEB_INTERNS_ID=$(ensure_group "vp-Interns-Web" "6-Week Web Intern Cohort")
DB_INTERNS_ID=$(ensure_group "vp-Interns-DB" "6-Week DB Intern Cohort")
AUDITORS_ID=$(ensure_group "vp-Auditors" "Compliance Auditors (Read-Only)")

echo "=== [2/2] Attaching Scoped Least-Privilege RBAC Locks (D07) ==="
# 1. vp-WebAdmins: Contributor on rg-vp-web + Network Contributor ONLY on snet-web
az role assignment create --assignee-object-id "$WEB_ADMINS_ID" --assignee-principal-type Group --role "Contributor" --scope "$WEB_RG_SCOPE" -o none
az role assignment create --assignee-object-id "$WEB_ADMINS_ID" --assignee-principal-type Group --role "Network Contributor" --scope "$WEB_SNET_SCOPE" -o none

# 2. vp-DBAdmins: Reader on rg-vp-db + Reader ONLY on snet-db
az role assignment create --assignee-object-id "$DB_ADMINS_ID" --assignee-principal-type Group --role "Reader" --scope "$DB_RG_SCOPE" -o none
az role assignment create --assignee-object-id "$DB_ADMINS_ID" --assignee-principal-type Group --role "Reader" --scope "$DB_SNET_SCOPE" -o none

# 3. vp-Interns-Web: Contributor on rg-vp-web + Network Contributor ONLY on snet-web
az role assignment create --assignee-object-id "$WEB_INTERNS_ID" --assignee-principal-type Group --role "Contributor" --scope "$WEB_RG_SCOPE" -o none
az role assignment create --assignee-object-id "$WEB_INTERNS_ID" --assignee-principal-type Group --role "Network Contributor" --scope "$WEB_SNET_SCOPE" -o none

# 4. vp-Interns-DB: Reader on rg-vp-db + Reader ONLY on snet-db
az role assignment create --assignee-object-id "$DB_INTERNS_ID" --assignee-principal-type Group --role "Reader" --scope "$DB_RG_SCOPE" -o none
az role assignment create --assignee-object-id "$DB_INTERNS_ID" --assignee-principal-type Group --role "Reader" --scope "$DB_SNET_SCOPE" -o none

# 5. vp-Auditors: Reader across all three vp-* Resource Groups
az role assignment create --assignee-object-id "$AUDITORS_ID" --assignee-principal-type Group --role "Reader" --scope "$SHARED_RG_SCOPE" -o none
az role assignment create --assignee-object-id "$AUDITORS_ID" --assignee-principal-type Group --role "Reader" --scope "$WEB_RG_SCOPE" -o none
az role assignment create --assignee-object-id "$AUDITORS_ID" --assignee-principal-type Group --role "Reader" --scope "$DB_RG_SCOPE" -o none

echo "SUCCESS: All Entra ID groups and scoped RBAC roles applied idempotently."
