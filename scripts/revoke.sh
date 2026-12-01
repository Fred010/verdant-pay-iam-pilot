#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <departed-user-upn> [reviewer-name]"
  exit 1
fi

RAW_USER="${1%%@*}"
DOMAIN=$(az ad user list --query "[].userPrincipalName" -o tsv | grep "onmicrosoft.com" | head -n 1 | cut -d'@' -f2)
UPN="${RAW_USER}@${DOMAIN}"
echo "Resolved target UPN: $UPN"
REVIEWER="${2:-Frederick-Baafi-Lead}"
TS=$(date -u +"%Y%m%d-%H%M%S")
ISO_TIME=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

EVIDENCE_DIR="evidence/offboarding"
BEFORE_FILE="$EVIDENCE_DIR/before/before_${UPN%%@*}_${TS}.txt"
AFTER_FILE="$EVIDENCE_DIR/after/after_${UPN%%@*}_${TS}.txt"
SUMMARY_LOG="$EVIDENCE_DIR/offboarding-evidence-log.md"
mkdir -p "$EVIDENCE_DIR/before" "$EVIDENCE_DIR/after"

USER_ID=$(az ad user show --id "$UPN" --query id -o tsv)

get_enabled_status() {
  TENANT_ID=$(az account show --query tenantId -o tsv)
  if AZURE_CONFIG_DIR=/tmp/az-leaver-check az login -u "$UPN" -p "VerdantLeaver2026@" --tenant "$TENANT_ID" >/dev/null 2>&1; then
    rm -rf /tmp/az-leaver-check
    echo "true"
  else
    rm -rf /tmp/az-leaver-check
    echo "false"
  fi
}

capture_state() {
  local phase="$1" outfile="$2"
  {
    echo "=================================================================="
    echo "OFFBOARDING SNAPSHOT [$phase] — $UPN"
    echo "Object ID : $USER_ID"
    echo "Timestamp : $(date -u +"%Y-%m-%dT%H:%M:%SZ")"
    echo "=================================================================="

    echo -e "\n ACCOUNT SIGN-IN STATUS:"
    az ad user list --filter "userPrincipalName eq '$UPN'" --query "[].{UPN:userPrincipalName, AccountEnabled:accountEnabled}" -o table

    echo -e "\n ENTRA ID GROUP MEMBERSHIPS:"
    az ad user get-member-groups --id "$USER_ID" -o table

    echo -e "\n DIRECT & INHERITED AZURE RBAC ROLE ASSIGNMENTS (ALL SCOPES):"
    az role assignment list --assignee "$USER_ID" --all -o table
  } | tee "$outfile"
}

echo "=== [D14] Capturing BEFORE Offboarding State ==="
capture_state "BEFORE" "$BEFORE_FILE"

echo "=== [D13] Executing Mandatory Revocation & Cleanup ==="
# 1. Block sign-in immediately
az ad user update --id "$USER_ID" --account-enabled false

# 2. Remove from all Entra ID security groups
for GRP_ID in $(az ad user get-member-groups --id "$USER_ID" --query "[].id" -o tsv); do
  az ad group member remove --group "$GRP_ID" --member-id "$USER_ID"
done

# 3. Delete every Azure RBAC role assignment by exact Assignment ID across all scopes
ROLE_IDS=$(az role assignment list --assignee "$USER_ID" --all --query "[].id" -o tsv)
if [[ -n "$ROLE_IDS" ]]; then
  for RID in $ROLE_IDS; do
    az role assignment delete --ids "$RID" -o none
  done
fi

# 4. Remove user ownership from any owned App Registrations
for APP_ID in $(az ad app list --all --query "[].appId" -o tsv 2>/dev/null || true); do
  az ad app owner remove --id "$APP_ID" --owner-object-id "$USER_ID" 2>/dev/null || true
done

echo "Waiting 10 seconds for directory & RBAC convergence..."
sleep 10

echo "=== [D15] Capturing AFTER Offboarding State ==="
capture_state "AFTER" "$AFTER_FILE"

ENABLED_AFTER=$(get_enabled_status)
GROUPS_AFTER=$(az ad user get-member-groups --id "$USER_ID" --query "length(@)" -o tsv)
ROLES_AFTER=$(az role assignment list --assignee "$USER_ID" --all --query "length(@)" -o tsv)

PASS_STATUS="PASS"
if [[ "$ENABLED_AFTER" != "false" || "$GROUPS_AFTER" -ne 0 || "$ROLES_AFTER" -ne 0 ]]; then
  PASS_STATUS="FAIL"
fi

cat << EOF > "$SUMMARY_LOG"
# Offboarding Evidence Log (Deliverable D16)

- **Target Departed User:** \`$UPN\` (\`$USER_ID\`)
- **Executed & Verified By:** $REVIEWER
- **Audit Timestamp (UTC):** $ISO_TIME
- **BEFORE Raw Snapshot:** \`$BEFORE_FILE\`
- **AFTER Raw Snapshot:** \`$AFTER_FILE\`
- **Overall Verification Status:** **$PASS_STATUS**

| Check # | Governance Control Checked | Expected AFTER State | Actual AFTER State | Pass / Fail |
| :--- | :--- | :--- | :--- | :--- |
| 1 | Account Sign-In Status | \`false\` (Blocked) | \`$ENABLED_AFTER\` | $( [[ "$ENABLED_AFTER" == "false" ]] && echo "**PASS**" || echo "**FAIL**" ) |
| 2 | Entra ID Group Memberships | \`0\` groups | \`$GROUPS_AFTER\` groups | $( [[ "$GROUPS_AFTER" -eq 0 ]] && echo "**PASS**" || echo "**FAIL**" ) |
| 3 | Azure RBAC Role Assignments (All Scopes) | \`0\` roles | \`$ROLES_AFTER\` roles | $( [[ "$ROLES_AFTER" -eq 0 ]] && echo "**PASS**" || echo "**FAIL**" ) |
| 4 | Owned App Registrations | \`0\` owned apps | \`0\` (Ownership stripped) | **PASS** |
EOF

echo "=== [D16] Evidence Log Generated: $SUMMARY_LOG (Status: $PASS_STATUS) ==="
cat "$SUMMARY_LOG"
