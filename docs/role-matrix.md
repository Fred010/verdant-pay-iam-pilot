# Phase 0: Role Matrix — Verdant Pay IAM (D01)

**Naming Standard:** `vp-` prefix on all Resource Groups, VNets, Subnets, Entra ID Groups, and Test Users  
**Region:** `southafricanorth`  
**Scope Isolation:** 3-Resource-Group architecture (`rg-vp-shared`, `rg-vp-web`, `rg-vp-db`)

| Entra ID Group / Identity | Target Scope(s) | Built-In Role(s) | Time-Bound (TTL) | Why This Level & Not Higher | What Breaks If Lower |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`vp-WebAdmins`** | 1. RG: `rg-vp-web`<br>2. Subnet: `snet-web` | 1. **Contributor** (`rg-vp-web`)<br>2. **Network Contributor** (`snet-web` only) | No (5-week audit review) | Manages web resources without `Owner` or `User Access Administrator`, blocking privilege escalation. Locked to `snet-web` so `snet-db` cannot be edited. | Cannot deploy web resources or attach NICs to `snet-web` across the resource group boundary. |
| **`vp-DBAdmins`** | 1. RG: `rg-vp-db`<br>2. Subnet: `snet-db` | 1. **Reader** (`rg-vp-db`)<br>2. **Reader** (`snet-db` only) | No (5-week audit review) | Enforces read-only default over fintech database tier; prevents accidental schema drops or firewall changes. | Cannot inspect DB resources in `rg-vp-db` or audit subnet rules on `snet-db`. |
| **`vp-Interns-Web`** | 1. RG: `rg-vp-web`<br>2. Subnet: `snet-web` | 1. **Contributor** (`rg-vp-web`)<br>2. **Network Contributor** (`snet-web` only) | **Yes** — 6-week sprint (`cleanup-interns.sh`) | Enables Day-1 web testing while isolating blast radius strictly to `rg-vp-web` and `snet-web`. | Constant `AuthorizationFailed` blockers on Day 1 when creating web resources. |
| **`vp-Interns-DB`** | 1. RG: `rg-vp-db`<br>2. Subnet: `snet-db` | 1. **Reader** (`rg-vp-db`)<br>2. **Reader** (`snet-db` only) | **Yes** — 6-week sprint (`cleanup-interns.sh`) | Allows inspecting DB resources and subnet topology without opening any write path to customer data. | Cannot view DB resources or verify subnet isolation rules. |
| **`vp-Auditors`** | `rg-vp-shared`, `rg-vp-web`, `rg-vp-db` | **Reader** (all 3 `vp-*` RGs) | **Yes** — 5-week audit window | Separation of duties: auditors inspect configurations and RBAC state without modifying resources. | Cannot verify least-privilege compliance across project scopes. |
| **`sp-verdantpay-ci`** | 1. 3 `vp-*` Resource Groups<br>2. Entra ID Directory | 1. **Contributor** + **User Access Admin** (3 `vp-*` RGs)<br>2. **Groups Admin** + **User Admin** + **App Admin** (Entra ID) | No (Rotated post-sprint; never Subscription `Owner`) | Automates infra, RBAC, and identity lifecycle without subscription-wide billing or cross-tenant control. | CI/CD pipeline fails when creating groups, assigning roles, or revoking user access. |

