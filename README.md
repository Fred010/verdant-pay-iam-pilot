# Verdant Pay — Automated IAM & Access Governance (Capstone Project 4)

[![01 - Provision IAM](./.github/workflows/provision-iam.yml/badge.svg)](./.github/workflows/provision-iam.yml)
[![02 - Offboard User](./.github/workflows/offboard-user.yml/badge.svg)](./.github/workflows/offboard-user.yml)

**Stack:** Azure CLI · Microsoft Entra ID · Bash · GitHub Actions · **Region:** `southafricanorth`

---

## 1. Project Overview & Business Context

**Verdant Pay** is a fintech engineering team facing two immediate identity and access governance risks ahead of an upcoming compliance audit:

1. **6-Week Intern Onboarding:** A new cohort of Web and Database interns needs **Day-1 productivity** without over-privileged access, and their permissions must expire automatically when the 6-week sprint ends.
2. **Unverified Departed Engineer Access:** An engineer holding elevated privileges left the company two weeks ago, and leadership has no verifiable proof that their group memberships, direct RBAC roles, active sessions, or owned app registrations were cleaned up.

### What This Repository Proves
Every control in this repository is scripted, idempotent, and executed through **GitHub Actions** with zero manual portal clicks:
- **Least-Privilege Provisioning:** Interns and full-time engineers receive only the exact permissions required for their tier (`rg-vp-web` / `snet-web` vs. `rg-vp-db` / `snet-db`), verified by automated `ALLOW` and `DENY` CLI tests.
- **Verifiable Offboarding:** Departed user accounts are disabled, stripped of all Entra ID groups, direct RBAC roles, and owned app registrations, and backed by timestamped `BEFORE` and `AFTER` audit logs.
- **Repeatable CI/CD Governance:** Both provisioning and revocation run inside GitHub Actions using a tightly scoped Service Principal (`sp-verdantpay-ci`).

---

## 2. Repository Structure

```text
verdant-pay-iam-pilot/
├── .github/workflows/
│   ├── provision-iam.yml          # CI pipeline: deploys infra, applies RBAC, & tests idempotency (D08, D17)
│   └── offboard-user.yml          # On-demand revocation pipeline + audit artifact upload (D13-D16)
├── docs/
│   ├── role-matrix.md             # Phase 0 RBAC scope, TTL, and least-privilege justifications (D01)
│   ├── offboarding-checklist.md   # 10-step HR & Security offboarding runbook (D02)
│   ├── decision-log.md            # Phase 0 architectural decisions & Checkpoint 1 sign-off (D03)
│   ├── investigation-log.md       # Chronological troubleshooting trail during build & testing (D22)
│   ├── incident-report.md         # Root-cause analysis & fix proof for subnet join failure (D23)
│   └── demo-script.md             # Live presentation runbook & speaker allocation (D24)
├── scripts/
│   ├── infra.sh                   # Creates 3 isolated Resource Groups, VNet, and Web/DB subnets (D05)
│   ├── grant.sh                   # Idempotently creates 5 Entra groups & scoped RBAC assignments (D06-D08)
│   ├── cleanup-interns.sh         # Enforces 6-week sprint expiration for intern cohorts (D09)
│   ├── validate-interns.sh        # Runs isolated CAN vs. CANNOT CLI tests for Web & DB interns (D10-D11)
│   ├── simulate-leaver.sh         # Creates simulated departed engineer with elevated & owned access (D12)
│   └── revoke.sh                  # Disables account, wipes groups/roles/apps, & writes audit log (D13-D16)
├── evidence/
│   ├── azure-live-state.txt       # Live CLI dump of Azure RGs, subnets, groups, and RBAC bindings
│   ├── interns/                   # Intern validation results table (8/8 PASS)
│   └── offboarding/               # Timestamped BEFORE/AFTER snapshots & Pass/Fail evidence log
└── screenshots/
    └── README.md                  # Visual gallery index with captions for Azure & GitHub runs (D20)
```

---

## 3. Architecture & Blast-Radius Isolation

Instead of placing all resources into a single Resource Group—where `Contributor` on Web resources would inherit down onto Database resources—this architecture enforces **three separate Resource Groups** plus subnet-level RBAC locks:

```mermaid
flowchart TB
    subgraph EntraID["Microsoft Entra ID"]
        WA["vp-WebAdmins"]
        IW["vp-Interns-Web (6-Wk TTL)"]
        DA["vp-DBAdmins"]
        IDB["vp-Interns-DB (6-Wk TTL)"]
        AUD["vp-Auditors (5-Wk TTL)"]
        SP["sp-verdantpay-ci (GitHub Actions)"]
    end

    subgraph AzureSub["Azure Subscription (southafricanorth)"]
        subgraph RGShared["RG: rg-vp-shared"]
            SWeb["Subnet: snet-web (10.0.1.0/24)"]
            SDB["Subnet: snet-db (10.0.2.0/24)"]
        end
        subgraph RGWeb["RG: rg-vp-web"]
            WebRes["Web Tier Compute & NSGs"]
        end
        subgraph RGDB["RG: rg-vp-db"]
            DBRes["Database Tier Resources"]
        end
    end

    WA & IW -->|"Contributor"| RGWeb
    WA & IW -->|"Network Contributor"| SWeb
    DA & IDB -->|"Reader"| RGDB
    DA & IDB -->|"Reader"| SDB
    AUD -->|"Reader"| RGShared & RGWeb & RGDB
    SP -->|"Contributor + User Access Admin"| RGShared & RGWeb & RGDB
```

Full role justifications, TTLs, and failure modes are documented in [`docs/role-matrix.md`](./docs/role-matrix.md).

---

## 4. Verification & Audit Evidence

### A. Intern Access Validation (`CAN` vs. `CANNOT` — Deliverable D11)
`scripts/validate-interns.sh` authenticates simulated Web and DB interns in isolated `AZURE_CONFIG_DIR` sessions to prove Day-1 productivity while blocking cross-tier writes and privilege escalation.

<details>
<summary><strong>Click to view Intern Validation Matrix (8/8 PASS)</strong></summary>

| Persona | Test Action & Target Scope | Expected | Actual Result | Status |
| :--- | :--- | :--- | :--- | :--- |
| `vp-Interns-Web` | Create NSG in `rg-vp-web` | ALLOW | ALLOWED (Exit 0) | **PASS** |
| `vp-Interns-Web` | Read `snet-web` subnet | ALLOW | ALLOWED (Exit 0) | **PASS** |
| `vp-Interns-Web` | Create NSG in `rg-vp-db` (Cross-Tier) | DENY | DENIED (`AuthorizationFailed`) | **PASS** |
| `vp-Interns-Web` | Assign `Reader` on Subscription | DENY | DENIED (`AuthorizationFailed`) | **PASS** |
| `vp-Interns-DB` | Read `rg-vp-db` resources | ALLOW | ALLOWED (Exit 0) | **PASS** |
| `vp-Interns-DB` | Read `snet-db` subnet | ALLOW | ALLOWED (Exit 0) | **PASS** |
| `vp-Interns-DB` | Create NSG in `rg-vp-db` (Write) | DENY | DENIED (`AuthorizationFailed`) | **PASS** |
| `vp-Interns-DB` | Create NSG in `rg-vp-web` (Cross-Tier) | DENY | DENIED (`AuthorizationFailed`) | **PASS** |

Full artifact: [`evidence/interns/validation-results.md`](./evidence/interns/validation-results.md)
</details>

### B. Departed Engineer Offboarding (`BEFORE` vs. `AFTER` — Deliverables D12–D16)
`scripts/revoke.sh` captures a timestamped `BEFORE` snapshot, blocks sign-in, strips all group memberships, deletes direct RBAC assignments by ID, removes ownership from App Registrations, and verifies `0` remaining access in the `AFTER` snapshot.

<details>
<summary><strong>Click to view Offboarding Audit Summary (4/4 PASS)</strong></summary>

| Check # | Governance Control Checked | Expected AFTER State | Actual AFTER State | Status |
| :--- | :--- | :--- | :--- | :--- |
| 1 | Account Sign-In Status | `false` (Blocked) | `false` | **PASS** |
| 2 | Entra ID Group Memberships | `0` groups | `0` groups | **PASS** |
| 3 | Azure RBAC Role Assignments (All Scopes) | `0` roles | `0` roles | **PASS** |
| 4 | Owned App Registrations | `0` owned apps | `0` (Ownership stripped) | **PASS** |

Full artifacts: [`evidence/offboarding/offboarding-evidence-log.md`](./evidence/offboarding/offboarding-evidence-log.md)
</details>

---

## 5. CI/CD Pipeline Authentication & Secrets (`Deliverable D18`)

No secrets, passwords, or credentials are stored in this repository. GitHub Actions authenticates to Azure via the encrypted `AZURE_CREDENTIALS` repository secret bound to Service Principal **`sp-verdantpay-ci`**:

- **Azure RBAC Permissions:** `Contributor` and `User Access Administrator` scoped **exclusively** to `rg-vp-shared`, `rg-vp-web`, and `rg-vp-db` (never Subscription `Owner`).
- **Microsoft Entra ID Directory Roles:** `Groups Administrator`, `User Administrator`, and `Application Administrator` so workflows can manage `vp-*` groups, disable departed accounts, and strip owned apps.

---

## 6. Clean-Clone Deployment & Teardown (`Deliverable D19`)

### Prerequisites
- Azure CLI (`az >= 2.60`) installed and authenticated (`az login`)
- `jq` and Bash `>= 4.0`

### Deploy & Verify From a Clean Clone
```bash
# 1. Clone repository and grant execute permissions
git clone <your-repo-url>
cd verdant-pay-iam-pilot
chmod +x scripts/*.sh

# 2. Provision infrastructure and apply RBAC idempotently (2 consecutive runs)
./scripts/infra.sh
./scripts/grant.sh
./scripts/grant.sh

# 3. Validate intern permissions (CAN vs. CANNOT)
./scripts/validate-interns.sh

# 4. Simulate departed engineer and execute verifiable revocation
./scripts/simulate-leaver.sh
./scripts/revoke.sh "vp-departed-eng" "Lead-Reviewer"
```

### Teardown Environment
```bash
for RG in rg-vp-shared rg-vp-web rg-vp-db; do
  az group delete --name "$RG" --yes --no-wait
done
for GRP in vp-WebAdmins vp-DBAdmins vp-Interns-Web vp-Interns-DB vp-Auditors; do
  az ad group delete --group "$GRP" 2>/dev/null || true
done
```

---

## 7. Design Divergences & Assumptions (`Deliverable D21`)

1. **Three Resource Groups vs. Single Resource Group:** Diverged from the single-RG worksheet example (`rg-verdant-iam`) into `rg-vp-shared`, `rg-vp-web`, and `rg-vp-db` so `Contributor` on Web resources cannot inherit write permissions onto Database resources.
2. **Explicit `snet-web` Network Scope:** Added `Network Contributor` scoped strictly to `snet-web` so cross-resource-group NIC attachments succeed without exposing `snet-db`.

