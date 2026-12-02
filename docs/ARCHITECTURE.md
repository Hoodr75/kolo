# Architecture

## Client

Kolo uses a feature-first layout. Each feature has three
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

## Backend: Firebase on Google Cloud (live)

**No money moves in Kolo.** "Add Money" records a contribution; it never
transfers funds. Kolo is a personal tracker with one owner per dataset, so
**Cloud Firestore** is the right store. There is no server to run, sync
works offline, and per-user security rules protect the data. A Postgres
double-entry ledger is only needed once an app actually holds or moves
money.

```mermaid
flowchart LR
  app[Kolo app] -- ID token + App Check --> fs[(Cloud Firestore<br/>africa-south1)]
  app -. anonymous sign-in .-> auth[Firebase Auth]
  web[kolo-portfolio.web.app] --- hosting[Firebase Hosting]
```

| Concern | What's in place |
| --- | --- |
| Project | `kolo-portfolio` on Firebase / Google Cloud. Spark (free) plan. |
| Accounts | **Firebase Auth.** Each install starts on a private anonymous account with no sign-up form. **Continue with Google** (Settings → Account) links that account, so the same data follows the person to any device. If that Google account already has Kolo data, the app switches to it. |
| Data | **Cloud Firestore** (Native mode), `africa-south1` (Johannesburg), delete protection on. Everything sits under `users/{uid}`. |
| Rules | [`firestore/firestore.rules`](../firestore/firestore.rules), deployed: owner-only access, money as integer kobo, typed and length-checked fields, no stored balances, no editing past contributions, no withdrawals from a locked goal, and owner erasure. |
| Client integrity | **App Check, enforced on Firestore.** Web: reCAPTCHA Enterprise, with a key limited to Kolo's domains. Android: Play Integrity (registered). iOS: App Attest with DeviceCheck fallback. Debug builds use debug providers. Requests without a valid token are refused, even when signed in. |
| API keys | Each key is locked to its app: web to `kolo-portfolio.web.app` and `firebaseapp.com`, Android to `com.portfolio.kolo` plus its signing SHA-1, iOS to its bundle ID. All three are limited to the five APIs Kolo uses: Auth, token refresh, Firestore, Installations and App Check. |
| Offline | Firestore's on-device cache on mobile. If the cloud can't be reached on first launch, `FallbackLedgerRepository` runs the session on built-in sample data, and Settings shows "Cloud sync: Off". |
| Hosting | The web demo is on Firebase Hosting with security headers (`firebase.json`). |

### Code

- [`core/firebase/firebase_options.dart`](../lib/core/firebase/firebase_options.dart): project config for web, Android and iOS.
- [`features/ledger/data/firestore_ledger_repository.dart`](../lib/features/ledger/data/firestore_ledger_repository.dart):
  anonymous sign-in, first-run seeding, reads (the last 120 days of
  activity), writes, and erasure. It also holds `FallbackLedgerRepository`.
- [`features/ledger/data/firestore_mappers.dart`](../lib/features/ledger/data/firestore_mappers.dart):
  pure conversion between models and documents. It's unit-tested.
- `main.dart`: starts Firebase and App Check. If Firebase can't start, the
  app runs on sample data instead of failing.

### Data model

```
users/{uid}
  firstName, lastName, expectedIncomeKobo, periodStartDay, createdAt

users/{uid}/categories/{categoryId}
  name, art, hue, budgetKobo, isBill, sort

users/{uid}/transactions/{txnId}
  title, amountKobo (int > 0), kind ('expense' | 'income'),
  categoryId?, date (timestamp), note?, recurring

users/{uid}/goals/{goalId}
  name, art, targetKobo, targetDate, monthlyPlanKobo, lockedUntil?

users/{uid}/goals/{goalId}/contributions/{contributionId}
  amountKobo (non-zero; negative = withdrawal), date, label
```

- **Amounts** are integers in kobo. The rules reject anything else.
- **A goal's saved amount** is never stored. The app adds up the
  contributions, so there's no balance a client could fake.
- **IDs** are generated on the client, so a write retried while offline
  can't create a duplicate.

### Operations

```bash
firebase deploy --only hosting        --project kolo-portfolio   # web demo
firebase deploy --only firestore:rules --project kolo-portfolio  # rules
```

### Next steps

- **Native builds under App Check enforcement:**
  - Debug builds print a debug token. Register it in Firebase → App Check → Apps → Manage debug tokens.
  - Android release builds need the release signing SHA-1 and SHA-256 registered: in Firebase, and on the Android API key.
  - Play Integrity only vouches for installs from Google Play.
  - iOS needs the Apple Team ID set in Firebase for App Attest.
  - Until these are done, those builds fall back to local sample data, and Settings shows "Cloud sync: Off".
- Add Sign in with Apple on iOS. App Store rules require it whenever Google sign-in is offered.
- Run rules tests against the Firebase emulator in CI.
