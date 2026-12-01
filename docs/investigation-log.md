# Build & Post-Demo Investigation Log (D22)

## Entry 1: Offboarding Direct Role Cleanup & CLI 2.93 Output Projection
- **Symptom:** Initial `scripts/revoke.sh` run removed all Entra ID groups (`0`), but `2` Resource-Group-scoped RBAC roles remained and `accountEnabled` printed blank in default table output.
- **Checks & Root Cause:**
  1. Verified group removal via `az ad user get-member-groups` -> `0` groups (ruled out Entra group failure).
  2. Listed role assignments via `az role assignment list --assignee "$USER_ID" --all` -> Confirmed RG-scoped assignments required explicit deletion by assignment `--ids`.
  3. Tested isolated `az login` as `vp-departed-eng` -> Rejected with `AADSTS50057: The user account is disabled` (proved account lock succeeded; CLI 2.93 omits `accountEnabled` from default table columns).

## Entry 2: Cross-Resource-Group Subnet Attachment Regression
- **Symptom:** Removing `Network Contributor` on `snet-web` caused NIC attachment in `rg-vp-web` to fail with `AuthorizationFailed` on `Microsoft.Network/virtualNetworks/subnets/join/action`.
- **Checks & Root Cause:**
  1. Checked `vp-Interns-Web` group membership -> User present (ruled out group onboarding failure).
  2. Checked `rg-vp-web` RBAC -> `Contributor` active (ruled out web compute RBAC).
  3. Checked `snet-web` RBAC in `rg-vp-shared` -> Empty `[]` (ruled in missing subnet join permission across resource groups).

