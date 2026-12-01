# Phase 0 Decision Log & Checkpoint 1 Sign-Off (D03)

- **3-Resource-Group Isolation:** Replaced the single-RG draft (`rg-verdant-iam`) with `rg-vp-shared`, `rg-vp-web`, and `rg-vp-db` so `Contributor` on Web never inherits down onto Database resources.
- **Explicit `snet-web` Network Scope:** Added `Network Contributor` scoped strictly to `snet-web` so web compute can bind NICs across the resource group boundary without exposing `snet-db`.
- **Entra Directory Roles on CI Service Principal:** Assigned `Groups Administrator`, `User Administrator`, and `Application Administrator` to `sp-verdantpay-ci` while keeping Azure RBAC locked strictly to the three `vp-*` Resource Groups.
- **Scripted 6-Week Intern Expiry:** Implemented `scripts/cleanup-interns.sh` to enforce cohort expiration deterministically on Entra ID Free tier (where native PIM expiration is unavailable).
- **Checkpoint 1 Sign-Off:** Approved by Squad Leads prior to running provisioning scripts.

