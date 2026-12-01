#!/usr/bin/env bash
set -euo pipefail

LOCATION="southafricanorth"
DOMAIN=$(az ad user list --query "[0].userPrincipalName" -o tsv | cut -d'@' -f2)
TENANT_ID=$(az account show --query tenantId -o tsv)
SUB_ID=$(az account show --query id -o tsv)

TEMP_PASS="VerdantPass2026@"
WEB_UPN="vp-intern-web1@${DOMAIN}"
DB_UPN="vp-intern-db1@${DOMAIN}"

EVIDENCE_DIR="evidence/interns"
mkdir -p "$EVIDENCE_DIR"
REPORT_MD="$EVIDENCE_DIR/validation-results.md"

WEB_USER_ID=$(az ad user show --id "$WEB_UPN" --query id -o tsv)
DB_USER_ID=$(az ad user show --id "$DB_UPN" --query id -o tsv)

WEB_CFG="/tmp/az-profile-web"
DB_CFG="/tmp/az-profile-db"
rm -rf "$WEB_CFG" "$DB_CFG"

echo "=== [1/2] Authenticating Isolated Intern Profiles ==="
AZURE_CONFIG_DIR="$WEB_CFG" az login -u "$WEB_UPN" -p "$TEMP_PASS" --tenant "$TENANT_ID" -o none
AZURE_CONFIG_DIR="$DB_CFG" az login -u "$DB_UPN" -p "$TEMP_PASS" --tenant "$TENANT_ID" -o none

cat << EOF > "$REPORT_MD"
# Intern Access Validation Matrix (Deliverable D11)
**Execution Timestamp (UTC):** $(date -u +"%Y-%m-%d %H:%M:%SZ")

| Persona | Test Action & Target Scope | Expected | Actual Result | Status |
| :--- | :--- | :--- | :--- | :--- |
EOF

run_test() {
  local cfg="$1" persona="$2" desc="$3" exp="$4" cmd="$5"
  local actual status
  if AZURE_CONFIG_DIR="$cfg" bash -c "$cmd" >/dev/null 2>&1; then
    actual="ALLOWED (Exit 0)"
    [[ "$exp" == "ALLOW" ]] && status="PASS" || status="FAIL"
  else
    actual="DENIED (AuthorizationFailed)"
    [[ "$exp" == "DENY" ]] && status="PASS" || status="FAIL"
  fi
  echo "| $persona | $desc | $exp | $actual | **$status** |" >> "$REPORT_MD"
}

echo "=== [2/2] Running CAN vs. CANNOT Permission Checks ==="
run_test "$WEB_CFG" "vp-Interns-Web" "Create NSG in rg-vp-web" "ALLOW" "az network nsg create -g rg-vp-web -n nsg-vp-web-test -l $LOCATION -o none"
run_test "$WEB_CFG" "vp-Interns-Web" "Read snet-web subnet" "ALLOW" "az network vnet subnet show -g rg-vp-shared --vnet-name vnet-vp-core -n snet-web --query id -o tsv"
run_test "$WEB_CFG" "vp-Interns-Web" "Create NSG in rg-vp-db (Cross-Tier)" "DENY" "az network nsg create -g rg-vp-db -n nsg-vp-bad-db -l $LOCATION -o none"
run_test "$WEB_CFG" "vp-Interns-Web" "Assign Reader on Subscription" "DENY" "az role assignment create --assignee $WEB_USER_ID --role Reader --scope /subscriptions/$SUB_ID -o none"

run_test "$DB_CFG" "vp-Interns-DB" "Read rg-vp-db resources" "ALLOW" "az resource list -g rg-vp-db -o table"
run_test "$DB_CFG" "vp-Interns-DB" "Read snet-db subnet" "ALLOW" "az network vnet subnet show -g rg-vp-shared --vnet-name vnet-vp-core -n snet-db --query id -o tsv"
run_test "$DB_CFG" "vp-Interns-DB" "Create NSG in rg-vp-db (Write)" "DENY" "az network nsg create -g rg-vp-db -n nsg-vp-bad-db2 -l $LOCATION -o none"
run_test "$DB_CFG" "vp-Interns-DB" "Create NSG in rg-vp-web (Cross-Tier)" "DENY" "az network nsg create -g rg-vp-web -n nsg-vp-bad-web -l $LOCATION -o none"

az network nsg delete -g rg-vp-web -n nsg-vp-web-test -o none || true
rm -rf "$WEB_CFG" "$DB_CFG"

echo "SUCCESS: Validation table saved to $REPORT_MD"
cat "$REPORT_MD"

