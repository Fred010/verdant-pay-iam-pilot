#!/usr/bin/env bash
set -euo pipefail

DOMAIN=$(az ad user list --query "[0].userPrincipalName" -o tsv | cut -d'@' -f2)
SUB_ID=$(az account show --query id -o tsv)
LEAVER_UPN="vp-departed-eng@${DOMAIN}"
TEMP_PASS="VerdantLeaver2026@"

echo "=== [D12] Simulating Departed Engineer with Elevated & Leftover Access ==="

USER_ID=$(az ad user show --id "$LEAVER_UPN" --query id -o tsv 2>/dev/null || \
  az ad user create \
    --display-name "VP Departed Engineer" \
    --user-principal-name "$LEAVER_UPN" \
    --password "$TEMP_PASS" \
    --force-change-password-next-sign-in false \
    --query id -o tsv)

# 1. Add to multiple security groups
az ad group member add --group "vp-WebAdmins" --member-id "$USER_ID" 2>/dev/null || true
az ad group member add --group "vp-DBAdmins" --member-id "$USER_ID" 2>/dev/null || true

# 2. Assign direct elevated RBAC roles
az role assignment create --assignee-object-id "$USER_ID" --assignee-principal-type User --role "Contributor" --scope "/subscriptions/$SUB_ID/resourceGroups/rg-vp-shared" -o none
az role assignment create --assignee-object-id "$USER_ID" --assignee-principal-type User --role "User Access Administrator" --scope "/subscriptions/$SUB_ID/resourceGroups/rg-vp-web" -o none

# 3. Create an owned App Registration (leftover non-human identity test)
APP_ID=$(az ad app list --display-name "vp-leaver-legacy-app" --query "[0].appId" -o tsv)
if [[ -z "$APP_ID" ]]; then
  APP_ID=$(az ad app create --display-name "vp-leaver-legacy-app" --query appId -o tsv)
  az ad app owner add --id "$APP_ID" --owner-object-id "$USER_ID"
fi

echo "SUCCESS: Simulated leaver created ($LEAVER_UPN) with groups, direct RBAC roles, and owned app ($APP_ID)."

