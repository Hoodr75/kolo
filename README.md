# Kolo

**Budget every naira. Watch your savings fill up.**

Kolo is a private savings and budget tracker for iOS and Android, built with
Flutter and designed to Apple's Human Interface Guidelines. It's named after
the clay *kolo* money box, and every savings goal is drawn as one that fills
as you save.

> Frontend preview. All data is generated sample data for a fictional person.
> The backend (Firebase Auth and Cloud Firestore) is designed but not built
> yet. See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) and
> [firestore/firestore.rules](firestore/firestore.rules).

| Overview | Budgets | Activity | Goals |
| --- | --- | --- | --- |
| ![Overview](docs/screenshots/03-overview-light.png) | ![Budgets](docs/screenshots/05-budgets-light.png) | ![Activity](docs/screenshots/06-activity-light.png) | ![Goals](docs/screenshots/07-goals-light.png) |
| ![Overview, dark](docs/screenshots/03-overview-dark.png) | ![Budgets, dark](docs/screenshots/05-budgets-dark.png) | ![Activity, dark](docs/screenshots/06-activity-dark.png) | ![Goals, dark](docs/screenshots/07-goals-dark.png) |

| Welcome | Lock | Goal | Settings |
| --- | --- | --- | --- |
| ![Welcome](docs/screenshots/01-welcome.png) | ![Lock screen](docs/screenshots/02-lock.png) | ![Goal detail](docs/screenshots/08-goal-detail-light.png) | ![Settings](docs/screenshots/09-settings-light.png) |

## Features

- **Safe to spend:** expected income minus your savings plan, bills and
  spending so far, with the working shown. A daily allowance comes with it.
- **Spending pace:** actual spending against an even spend of your budget,
  plus one plain sentence comparing with the last period.
- **Budgets by category:** each shows *On track*, *At risk* or *Over budget*,
  a mark for where spending should be today, a period history, a daily chart,
  and a suggested budget from your recent average.
- **Payday periods:** budgets run from the 25th by default, or any day you
  choose.
- **Activity:** search, filters, sticky day headers with daily totals, swipe
  to delete with Undo, and recategorising.
- **Savings goals:** shows what you need to save per month to hit the date,
  when you'll finish at the current pace, and an optional lock. Breaking a
  lock needs Face ID or your PIN.
- **Privacy:** hide amounts everywhere, including in what VoiceOver reads.

## Security

- **PIN:** six digits, with weak PINs rejected. Stored as a PBKDF2-SHA256
  hash in the iOS Keychain or Android Keystore.
- **Face ID, Touch ID and fingerprint:** bound to a hardware-protected secret,
  not to a true/false callback. Enrolling a new face or finger turns
  biometric unlock off until you set it up again.
- **Wrong PINs:** waits escalate after repeated mistakes, and local data is
  erased on the tenth.
- **Session:** auto-lock, an idle timeout, an app-switcher privacy cover, and
  `FLAG_SECURE` on Android.
- **Sensitive actions:** breaking a savings lock, changing the PIN and erasing
  data all require Face ID or your PIN again.

The full OWASP MASVS mapping, and the gaps still open, are in
[docs/SECURITY.md](docs/SECURITY.md).

## Design

The interface uses iOS semantic colours, the iOS text styles and system
components. It works in light and dark mode and with Increase Contrast, and
supports Dynamic Type up to 200%. Every chart has a spoken summary, and status
never relies on colour alone. The research, colour tokens with contrast
ratios, and HIG trade-offs are in [docs/DESIGN.md](docs/DESIGN.md).

## Run it

```bash
flutter pub get
flutter run                 # iOS simulator or Android emulator; biometrics need a device or simulator enrolment
flutter run -d chrome       # interface demo; no biometrics on the web
flutter test                # 40 tests
flutter analyze
```

Requirements: Flutter 3.44 or later (Dart 3.12), iOS 13 or later, Android 9
or later (API 28, needed for biometric-bound Keystore keys).

For release builds, add obfuscation:

```bash
flutter build ipa --obfuscate --split-debug-info=build/symbols
flutter build appbundle --obfuscate --split-debug-info=build/symbols
```

## Stack

Flutter (Cupertino) · Riverpod 3 · local_auth · flutter_secure_storage ·
crypto · intl · shared_preferences

## Project layout

Each feature has its own folder split into `data/`, `domain/` and
`presentation/`, with shared plumbing in `core/` and `shared/`. Details are in
[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).
