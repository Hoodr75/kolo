# Security

Kolo is a finance app, so it treats every amount on screen as sensitive. This
document maps what the client does today to the
[OWASP MASVS v2](https://mas.owasp.org/MASVS/) controls. It also lists, without
dressing them up, the gaps that need a backend or native work.

> **Status:** the app syncs to Cloud Firestore (`kolo-portfolio`, africa-south1)
> through anonymous Firebase Auth, with deployed security rules and App Check
> wired in. Controls that still need work are listed under *Planned*.

## Summary

| Control | What Kolo does | Where |
| --- | --- | --- |
| **MASVS-STORAGE-1:** sensitive data stored securely | The PIN is never stored. A salted PBKDF2-HMAC-SHA256 hash (120k iterations, 16-byte salt) is stored in the iOS Keychain (`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`, never synced to iCloud) or in the Android Keystore with AES-GCM. | `features/auth/data/pin_hasher.dart`, `core/storage/secure_vault.dart` |
| **MASVS-STORAGE-2:** no leakage | Logging is off in release builds. Android backups and device-to-device transfer are disabled (`allowBackup=false`, `dataExtractionRules`). Keychain items left by an earlier install are wiped on first launch, because iOS keeps them after the app is deleted. | `main.dart`, `AndroidManifest.xml`, `res/xml/data_extraction_rules.xml` |
| **MASVS-AUTH-2:** local authentication done properly | Biometrics are **bound to cryptography**. A random 256-bit secret sits in a Keychain item protected with `biometryCurrentSet`, or behind an Android Keystore key that needs Class 3 biometrics. Unlocking means the OS releasing that secret, and only its SHA-256 digest is stored for comparison. Hooking the biometric prompt to return "true" therefore unlocks nothing (MASTG-TEST-0267). Enrolling a new face or finger invalidates the item, and the app explains this and falls back to the PIN. | `features/auth/data/biometric_gate.dart`, `features/auth/presentation/controllers/auth_controller.dart` |
| PIN attempt limits | The first 4 mistakes are free. After that the waits escalate: 30 s, 1 min, 5 min, 15 min, then 1 h. The 10th mistake erases local data. The counter is persisted, so restarting the app doesn't reset it. | `features/auth/domain/pin_policy.dart` |
| PIN quality | Rejects repeated digits, ascending or descending runs (with wrap-around) and common PINs. Comparisons are constant-time. | `features/auth/domain/pin_policy.dart`, `features/auth/data/pin_hasher.dart` |
| Session | Locks after the chosen Auto-Lock delay in the background (Immediately, 30 s, 1 min or 5 min) and after 5 minutes without a touch. While locked, the app underneath is excluded from screen readers and gets no input. | `app/app.dart` |
| **MASVS-AUTH-3:** step-up for sensitive actions | Biometrics or the PIN is required to break a savings lock, change the PIN or erase data. Turning biometrics *off* requires the PIN, not a biometric. | `features/auth/presentation/widgets/reauth_sheet.dart` |
| **MASVS-PLATFORM-3:** secure UI | The screen is covered whenever the app is inactive, so the app-switcher snapshot never shows balances. Android uses `FLAG_SECURE` (no screenshots, screen recording or recent-apps preview). PIN entry uses an in-app keypad, so there's no keyboard cache or third-party keyboard. Amount fields turn off suggestions. "Hide amounts" also masks what VoiceOver and TalkBack read out. | `app/app.dart`, `MainActivity.kt`, `features/auth/presentation/widgets/pin_entry.dart`, `shared/widgets/amount_text.dart` |
| Transport | Android sets `usesCleartextTraffic=false`. iOS App Transport Security is left at its secure default. | `AndroidManifest.xml` |

## Planned (needs a backend or native work)

1. **Firestore rules are deployed**: owner-only access, field validation, no
   stored balances, no editing past contributions, no withdrawals from a
   locked goal, and owner erasure. Next, test them in CI with the Firebase
   emulator.
2. **Data at rest.** Firestore's offline cache is stored in the app sandbox.
   It relies on iOS Data Protection and Android file-based encryption, not
   app-level encryption. The app PIN controls who can see it in the app, not
   the file. If that isn't enough, turn off persistence or encrypt sensitive
   fields before writing them.
3. **Attestation is enforced on Firestore.** Web uses reCAPTCHA Enterprise
   and Android uses Play Integrity; both are registered. A signed-in request
   without a valid App Check token is refused (verified). Next, register the
   debug tokens, release SHA fingerprints and the Apple Team ID, so native
   builds pass too.
4. **API keys are restricted.** Each key is limited to its own app (web
   referrers, Android package plus SHA-1, iOS bundle ID) and to five APIs.
   Requests from other sites are refused (verified).
5. **MASVS-RESILIENCE:** release builds with
   `--obfuscate --split-debug-info`, plus root and jailbreak, hooking and
   debugger detection (for example freeRASP). Not implemented yet.
6. **Network:** TLS 1.2 or later only. Decide on certificate or public-key
   pinning together with how the backend rotates its certificates.
6. **Account recovery.** "Forgot PIN" currently erases local data, because
   there is nothing to recover from. With Firebase Auth, it becomes signing
   in again, then setting a new PIN; the data comes back from Firestore.
7. **Lockout clock.** The PIN lockout uses the device clock, which someone
   with the phone in hand could change. The app PIN only protects local
   access; Firestore access depends on the Firebase Auth session, not on the
   PIN.

## Web build

The web build exists to demo the interface. Browser storage isn't
hardware-backed, the hashing runs fewer iterations, and there are no
biometrics. Don't treat the web build as a secure client.

## Reporting

Please report vulnerabilities privately to the repository owner rather than in
a public issue.
