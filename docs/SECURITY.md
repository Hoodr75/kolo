# Security

Kolo is a finance app, so it treats every amount on screen as sensitive. This
document maps what the client does today to the
[OWASP MASVS v2](https://mas.owasp.org/MASVS/) controls. It also lists, without
dressing them up, the gaps that need a backend or native work.

> **Status:** frontend preview with sample data. There is no server yet, so
> controls that need one are listed under *Planned*.

## Summary

| Control | What Kolo does | Where |
| --- | --- | --- |
| **MASVS-STORAGE-1:** sensitive data stored securely | The PIN is never stored. A salted PBKDF2-HMAC-SHA256 hash (120k iterations, 16-byte salt) is stored in the iOS Keychain (`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`, never synced to iCloud) or in the Android Keystore with AES-GCM. | `lib/security/pin_hasher.dart`, `lib/security/vaults.dart` |
| **MASVS-STORAGE-2:** no leakage | Logging is off in release builds. Android backups and device-to-device transfer are disabled (`allowBackup=false`, `dataExtractionRules`). Keychain items left by an earlier install are wiped on first launch, because iOS keeps them after the app is deleted. | `lib/main.dart`, `AndroidManifest.xml`, `res/xml/data_extraction_rules.xml` |
| **MASVS-AUTH-2:** local authentication done properly | Biometrics are **bound to cryptography**. A random 256-bit secret sits in a Keychain item protected with `biometryCurrentSet`, or behind an Android Keystore key that needs Class 3 biometrics. Unlocking means the OS releasing that secret, and only its SHA-256 digest is stored for comparison. Hooking the biometric prompt to return "true" therefore unlocks nothing (MASTG-TEST-0267). Enrolling a new face or finger invalidates the item, and the app explains this and falls back to the PIN. | `lib/security/vaults.dart`, `lib/security/auth_controller.dart` |
| PIN attempt limits | The first 4 mistakes are free. After that the waits escalate: 30 s, 1 min, 5 min, 15 min, then 1 h. The 10th mistake erases local data. The counter is persisted, so restarting the app doesn't reset it. | `lib/security/pin_policy.dart` |
| PIN quality | Rejects repeated digits, ascending or descending runs (with wrap-around) and common PINs. Comparisons are constant-time. | `pin_policy.dart`, `pin_hasher.dart` |
| Session | Locks after the chosen Auto-Lock delay in the background (Immediately, 30 s, 1 min or 5 min) and after 5 minutes without a touch. While locked, the app underneath is excluded from screen readers and gets no input. | `lib/app.dart` |
| **MASVS-AUTH-3:** step-up for sensitive actions | Biometrics or the PIN is required to break a savings lock, change the PIN or erase data. Turning biometrics *off* requires the PIN, not a biometric. | `lib/features/lock/reauth.dart` |
| **MASVS-PLATFORM-3:** secure UI | The screen is covered whenever the app is inactive, so the app-switcher snapshot never shows balances. Android uses `FLAG_SECURE` (no screenshots, screen recording or recent-apps preview). PIN entry uses an in-app keypad, so there's no keyboard cache or third-party keyboard. Amount fields turn off suggestions. "Hide amounts" also masks what VoiceOver and TalkBack read out. | `lib/app.dart`, `MainActivity.kt`, `lib/ui/pin_entry.dart`, `lib/ui/amount_text.dart` |
| Transport | Android sets `usesCleartextTraffic=false`. iOS App Transport Security is left at its secure default. | `AndroidManifest.xml` |

## Planned (needs a backend or native work)

1. **Server-side verification and attempt counting.** The lockout currently uses
   the device clock, which a person with physical access could change. With
   the API, PIN or biometric unlock should release a short-lived token from
   the server, and the attempt counter should live server-side.
2. **Encrypt the ledger at rest.** Data is in memory today. When it's stored on
   the device, use an encrypted database (SQLCipher or drift with
   `sqlcipher_flutter_libs`) with its key wrapped by the Keystore or Keychain.
3. **Attestation:** Firebase App Check with App Attest on iOS and Play
   Integrity on Android, so the API only serves genuine app builds.
4. **MASVS-RESILIENCE:** release builds with
   `--obfuscate --split-debug-info`, plus root and jailbreak, hooking and
   debugger detection (for example freeRASP). Not implemented yet.
5. **Network:** TLS 1.2 or later only. Decide on certificate or public-key
   pinning together with how the backend rotates its certificates.
6. **Account recovery.** "Forgot PIN" currently erases local data, because
   there is nothing to recover from. With accounts (Identity Platform), it
   becomes re-authentication followed by setting a new PIN.

## Web build

The web build exists to demo the interface. Browser storage isn't
hardware-backed, the hashing runs fewer iterations, and there are no
biometrics. Don't treat the web build as a secure client.

## Reporting

Please report vulnerabilities privately to the repository owner rather than in
a public issue.
