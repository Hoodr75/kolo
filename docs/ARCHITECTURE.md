# Architecture

## Today: the Flutter client

```
lib/
├── main.dart              Bootstrap: secure storage, reinstall wipe, provider overrides
├── app.dart               Session rules: auto-lock, idle timeout, app-switcher shield, lock overlay
├── core/                  Design tokens (theme.dart), money and date formatting (format.dart)
├── data/                  Models, budget periods, demo seed, LedgerRepository interface
├── security/              PIN policy and hashing, Keychain/Keystore vaults, biometric gate, AuthController
├── state/                 Riverpod providers: ledger (optimistic updates), insights, preferences
├── ui/                    Shared components: rows, charts, kolo vessel, PIN pad, sheets
└── features/              onboarding · lock · overview · budgets · activity · goals · settings
```

**State:** Riverpod 3. `AuthController` is a small state machine:
`loading → needsSetup | locked ⇄ unlocked`. `LedgerController` applies each
change to the screen immediately, then rolls it back if the repository write
fails.

**Money:** stored as integer kobo everywhere. Formatting happens only at the
edge, in `Money`.

**Data boundary:** every read and write goes through `LedgerRepository`.
`DemoLedgerRepository` serves deterministic sample data (stable per budget
period, always relative to today), with a simulated network delay. Swapping
in an API-backed implementation needs no UI changes.

**Testing:** 40 tests cover the security logic, budget maths, formatting and
end-to-end flows:

- PBKDF2 output checked against published test vectors.
- Lockout escalation, persistence across restarts and erasure.
- Biometric unlock with a forged result, a changed enrolment and a cancel.
- Safe-to-spend and pace maths.
- First run → PIN → Overview → lock → unlock.
- Layout with no overflow at 320 pt and 200% text, at default text, and on tablet.

## Next: backend on Google Cloud (proposed)

```mermaid
flowchart LR
  app[Kolo app<br/>iOS · Android] -- App Check token + ID token --> lb[Cloud Load Balancing<br/>+ Cloud Armor]
  lb --> api[Kolo API<br/>Cloud Run]
  api --> sql[(Cloud SQL<br/>PostgreSQL)]
  api --> kms[Cloud KMS<br/>field encryption keys]
  api --> sm[Secret Manager]
  api --> ps[Pub/Sub] --> worker[Cloud Run jobs<br/>bank-feed sync, insights]
  idp[Identity Platform] -. verifies .-> api
  app -. sign-in .-> idp
  api --> log[Cloud Logging<br/>PII-redacted] --> mon[Cloud Monitoring<br/>alerts]
```

| Concern | Choice | Why |
| --- | --- | --- |
| Accounts | **Identity Platform** (phone number + passkeys) | Managed, supports passkeys and multi-factor authentication, and issues ID tokens the API verifies. |
| API | **Cloud Run**, stateless, behind HTTPS Load Balancing with **Cloud Armor** | Scales to zero for a young product. Cloud Armor adds WAF rules and rate limits. |
| Ledger store | **Cloud SQL for PostgreSQL** | A ledger needs ACID transactions, constraints and integer-kobo columns. Use a private IP and IAM database authentication. |
| Sensitive fields | **Cloud KMS** envelope encryption | Account numbers and notes are encrypted at the field level, with keys rotated by KMS. |
| Client integrity | **Firebase App Check** (App Attest, Play Integrity) | The API rejects calls from modified or emulated clients. |
| Async work | **Pub/Sub** with **Cloud Run jobs** | Bank-feed imports (a Nigerian open-banking provider) and nightly insights. |
| Secrets | **Secret Manager** | No secrets in images or environment files. |
| Observability | Cloud Logging (with PII redaction in the API), Cloud Monitoring, Error Reporting | |
| Region | Choose with legal review of the Nigeria Data Protection Act 2023 | Data residency and cross-border transfer rules decide this. `africa-south1` (Johannesburg) is the nearest GCP region to Nigeria. |
| CI/CD | Cloud Build → Artifact Registry → Cloud Run, with Workload Identity Federation for GitHub Actions | No long-lived service-account keys. |

### API sketch

```
POST /v1/session/unlock        device-bound unlock → short-lived access token
GET  /v1/ledger?period=…       categories, transactions, goals for a period
POST /v1/transactions          idempotency key required
PATCH /v1/categories/{id}      budget
POST /v1/goals/{id}/contributions
POST /v1/goals/{id}/lock:break step-up token required
```

Every write takes an `Idempotency-Key` header, because mobile networks retry.
