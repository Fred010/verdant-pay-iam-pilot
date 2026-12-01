# Intern Access Validation Matrix (Deliverable D11)
**Execution Timestamp (UTC):** 2026-11-30 13:28:30Z

| Persona | Test Action & Target Scope | Expected | Actual Result | Status |
| :--- | :--- | :--- | :--- | :--- |
| vp-Interns-Web | Create NSG in rg-vp-web | ALLOW | ALLOWED (Exit 0) | **PASS** |
| vp-Interns-Web | Read snet-web subnet | ALLOW | ALLOWED (Exit 0) | **PASS** |
| vp-Interns-Web | Create NSG in rg-vp-db (Cross-Tier) | DENY | DENIED (AuthorizationFailed) | **PASS** |
| vp-Interns-Web | Assign Reader on Subscription | DENY | DENIED (AuthorizationFailed) | **PASS** |
| vp-Interns-DB | Read rg-vp-db resources | ALLOW | ALLOWED (Exit 0) | **PASS** |
| vp-Interns-DB | Read snet-db subnet | ALLOW | ALLOWED (Exit 0) | **PASS** |
| vp-Interns-DB | Create NSG in rg-vp-db (Write) | DENY | DENIED (AuthorizationFailed) | **PASS** |
| vp-Interns-DB | Create NSG in rg-vp-web (Cross-Tier) | DENY | DENIED (AuthorizationFailed) | **PASS** |
