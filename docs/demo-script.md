# Live Demo Speaker Plan & Runbook (D24)

**Target Duration:** 12–15 Minutes (~2.5 minutes per squad)

- **Squad A (Design — 2.5 mins):** Walk through [`docs/role-matrix.md`](./role-matrix.md) (`D01`) and [`docs/offboarding-checklist.md`](./offboarding-checklist.md) (`D02`), explaining the 3-Resource-Group boundary and read-only DB default.
- **Squad B (Provisioning — 2.5 mins):** Walk through `scripts/infra.sh` (`D05`), `scripts/grant.sh` (`D06`-`D08`), and `scripts/cleanup-interns.sh` (`D09`), demonstrating idempotent execution.
- **Squad C (Intern Validation — 2.5 mins):** Show [`evidence/interns/validation-results.md`](../evidence/interns/validation-results.md) (`D11`) proving all 8 `ALLOW` and `DENY` checks via isolated `AZURE_CONFIG_DIR` sessions.
- **Squad D (Offboarding — 2.5 mins):** Show [`evidence/offboarding/offboarding-evidence-log.md`](../evidence/offboarding/offboarding-evidence-log.md) (`D16`) and trigger `02 - Offboard Departed User` live in GitHub Actions (`D13`-`D15`).
- **Squad E (CI/CD & Incident — 2.5 mins):** Show green GitHub Actions runs (`D17`), `AZURE_CREDENTIALS` least-privilege scope (`D18`), and [`docs/incident-report.md`](./incident-report.md) (`D23`).

