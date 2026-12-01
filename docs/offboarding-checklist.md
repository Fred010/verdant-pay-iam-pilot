# Phase 0: HR & Security Offboarding Checklist (D02)

Plain-English offboarding runbook for HR coordinators, paired with the exact CLI checks automated in `scripts/revoke.sh`.

| Step | Plain-English Action (HR) | Security Control | Automated CLI Check (`scripts/revoke.sh`) |
| :--- | :--- | :--- | :--- |
| 1 | Log leaver's name, email (UPN), last day, and ticket ID | Targets exact identity and creates audit trail | `az ad user show --id "<upn>"` |
| 2 | Block corporate sign-in immediately | Stops new authentication while cleanup runs | `az ad user update --id "<id>" --account-enabled false` |
| 3 | Force-logout active sessions and tokens | Closes cached token persistence window | Graph `revokeSignInSessions` |
| 4 | Save **BEFORE** group memberships | Proves group-inherited access prior to removal | `az ad user get-member-groups --id "<id>" -o table` |
| 5 | Remove from all Entra ID security groups | Strips all group-inherited RBAC permissions | `az ad group member remove --group "<gid>" --member-id "<id>"` |
| 6 | Save **BEFORE** direct RBAC assignments | Catches direct "just-in-case" role assignments | `az role assignment list --assignee "<id>" --all -o table` |
| 7 | Delete every direct RBAC role assignment by ID | Eliminates direct privilege escalation paths | `az role assignment delete --ids "<role-id>"` |
| 8 | Strip ownership from any App Registrations | Prevents orphaned apps from acting as backdoors | `az ad app owner remove --id "<appId>" --owner-object-id "<id>"` |
| 9 | Rotate shared keys & remove GitHub repo access | Revokes external CI/CD and secret access | Rotate `AZURE_CREDENTIALS` / remove from GitHub |
| 10 | Capture **AFTER** state & verify `0` access | Proves access is gone (`PASS` assertion) | Re-run checks & save `offboarding-evidence-log.md` |

