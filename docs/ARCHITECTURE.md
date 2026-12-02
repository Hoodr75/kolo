# Architecture

## Client

Kolo uses the same per-feature layout as Stackly. Each feature has three
folders:

- `data/`: repositories and platform services.
- `domain/`: models and pure business rules, with no Flutter widgets.
- `presentation/`: controllers, screens and widgets.

Anything used across features lives in `core/`. Shared design tokens and
widgets live in `shared/`.

```
lib/
├── main.dart                       Bootstrap: storage, reinstall wipe, provider overrides
├── app/app.dart                    Session rules: auto-lock, idle timeout, app-switcher shield, lock overlay
├── core/
│   ├── money/money.dart            Money formatting (integer kobo in, ₦ out)
│   ├── dates/dates.dart            Date formatting
│   ├── storage/secure_vault.dart   Keychain / Keystore wrapper
│   └── providers.dart              Clock, vault, biometrics, preferences providers
├── shared/
│   ├── design_system/theme.dart    Colour, type and spacing tokens
│   └── widgets/                    Cards, buttons, sheets, rows, amount text, kolo vessel
└── features/
    ├── ledger/                     Data shared by every money feature
    │   ├── data/                   LedgerRepository (demo, later Firestore), demo seed
    │   ├── domain/                 LedgerData, Profile
    │   └── presentation/controllers/   LedgerController (optimistic updates)
    ├── budgets/                    domain: BudgetCategory, BudgetPeriod, PeriodSummary (safe to spend, pace)
    ├── activity/                   domain: Txn, groupByDay · presentation: list, detail, add sheet
    ├── goals/                      domain: SavingsGoal, Contribution · presentation: list, detail, sheets
    ├── auth/                       domain: PIN policy, auth state · data: PIN hashing, biometric gate
    │                               presentation: AuthController, lock screen, PIN pad, re-auth sheet
    ├── onboarding/                 welcome, create PIN, biometric offer
    ├── overview/                   home screen and safe-to-spend card
    ├── settings/                   domain: Preferences · presentation: settings screens
    └── shell/                      tab bar
```

The `test/` folder mirrors this layout (`test/features/auth/...`,
`test/features/budgets/...`), plus app-level flow and layout tests in
`test/app/`.

**State:** Riverpod 3. `AuthController` is a small state machine:
`loading → needsSetup | locked ⇄ unlocked`. `LedgerController` applies each
change to the screen immediately, then rolls it back if the write fails.

**Money:** stored as integer kobo everywhere. Formatting happens only at the
edge, in `Money`.

## Backend: Firebase on Google Cloud

**No money moves in Kolo.** "Add Money" records a contribution; it never
transfers funds. Kolo is a personal tracker with one owner per dataset, so
**Cloud Firestore** is the right store. There is no server to run, sync
works offline by default, and per-user security rules protect the data. The
Stackly pattern of a Postgres double-entry ledger is only needed once an app
actually holds or moves money.

```mermaid
flowchart LR
  app[Kolo app] -- Firebase Auth ID token + App Check --> fs[(Cloud Firestore)]
  app -. sign-in .-> auth[Firebase Auth<br/>Apple · Google · phone]
  fs -- daily export --> bq[(BigQuery)]
  fs -. triggers .-> fn[Cloud Functions<br/>optional: totals, reminders]
```

| Concern | Choice |
| --- | --- |
| Accounts | **Firebase Auth**: Sign in with Apple, Google, or phone number. Sign-in only comes in at backup or sync time, so the app stays usable without an account. |
| Data | **Cloud Firestore** in Native mode. All data sits under `users/{uid}`, and every read and write is owner-only. See [`firestore/firestore.rules`](../firestore/firestore.rules). |
| Client integrity | **Firebase App Check** with App Attest on iOS and Play Integrity on Android. |
| Offline | Firestore's on-device cache, which is on by default on mobile. Writes queue while offline and sync later. |
| Totals | Worked out on the device. A budget period has a few hundred transactions at most. Cloud Functions are only needed for push reminders. |
| Analytics | The managed export from Firestore to BigQuery, with no personal data in dashboards. |
| Location | The nearest Firestore location that the Nigeria Data Protection Act 2023 allows. Decide with legal review. |

### Data model

```
users/{uid}
  firstName, lastName, expectedIncomeKobo, periodStartDay, createdAt

users/{uid}/categories/{categoryId}
  name, icon, color, budgetKobo, isBill, sort

users/{uid}/transactions/{txnId}
  title, amountKobo (int > 0), kind ('expense' | 'income'),
  categoryId?, date (timestamp), note?, recurring, createdAt, updatedAt

users/{uid}/goals/{goalId}
  name, icon, targetKobo, targetDate, monthlyPlanKobo, lockedUntil?, savedKobo

users/{uid}/goals/{goalId}/contributions/{contributionId}
  amountKobo (non-zero; negative = withdrawal), date, label
```

- Amounts are **integers in kobo**. The security rules reject anything else.
- `savedKobo` on a goal is a running total. It's updated in the same Firestore
  transaction (`runTransaction`) that writes the contribution.
- The Activity tab queries `transactions` with `where(date >= periodStart,
  date < periodEnd)` and `orderBy(date, desc)`. That needs only the
  automatic single-field index.
- IDs are generated on the client (`doc().id`), so a write retried while
  offline can't create a duplicate.

### Swapping it in

`FirestoreLedgerRepository` will implement the existing `LedgerRepository`
interface in `features/ledger/data/`. No screen changes. Adding it brings
in `firebase_core`, `firebase_auth`, `cloud_firestore` and
`firebase_app_check`, and raises the minimum iOS version to what the
Firebase SDK requires.
