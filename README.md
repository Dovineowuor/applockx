# AppLockX — Flutter Scaffold

Device Security Control Plane (DSCP): application-level locking, adaptive
authentication, and enterprise-grade device governance, built per the
AppLockX Whitepaper (v4.1) and Feature Specification Document (v1.0).

## Design system

Minimal, dark, "active scan" futurism:

- **Color** — near-black base (`#06080B`) with layered glass surfaces
  (translucent fill + hairline border) and a signature violet→cyan gradient
  (`#7C5CFC` → `#22D3EE`) reserved for accents, active states, and glow.
  Semantic risk colors (trusted/caution/untrusted) stay desaturated to fit.
- **Type** — Space Grotesk for display/titles (geometric, technical), Inter
  for body text, JetBrains Mono for metrics/risk-%/timestamps — a console
  pairing distinct from a single flat sans everywhere.
- **Surfaces** — `GlassSurface` (`core/widgets/glass_surface.dart`) is the
  shared blurred/translucent panel used for every card, key, and chip;
  `gradientBorder: true` traces the signature gradient for elevated states.
- **Signature motion** — `ScanRing` (`core/widgets/scan_ring.dart`), a slow
  rotating gradient sweep around the dashboard's risk indicator, the one
  deliberate animated moment; everything else stays still.

## Architecture

Clean Architecture, four layers as defined in the whitepaper:

1. **Flutter Application Layer** (`lib/features/*/presentation`) — screens,
   Riverpod providers, PIN/unlock UI, dashboards.
2. **Native Android Security Bridge** (`android/.../security/`) — MethodChannel
   + EventChannel surface: `AppLockAccessibilityService`,
   `AppLockDeviceAdminReceiver`, `AppLockNotificationListenerService`,
   `BootReceiver`, `EnforcementForegroundService`.
3. **Security Core Engine** (`lib/core`, feature `domain`/`data` layers) —
   PIN hashing, session lifecycle, policy evaluation, secure storage.
4. **Android System Layer** — OS APIs consumed through the bridge.

## Module map (FSD → code)

| FSD Module | Implementation |
|---|---|
| Authentication Engine | `features/auth` (PIN pad, biometric, passkey toggle) |
| App Lock Engine | `features/app_lock` + `AppLockAccessibilityService` |
| Session Manager | `features/session` |
| Policy Engine | `features/policy` |
| Anti-Theft Engine | `features/anti_theft` (adaptive risk scoring) |
| Persistence Engine | `BootReceiver` + `EnforcementForegroundService` |
| Device Policy Controller | `features/dpc` + `AppLockDeviceAdminReceiver` |
| Notification Privacy | `features/notification_privacy` + `AppLockNotificationListenerService` |
| File Protection | `features/file_protection` |
| Activity Logging | `features/activity_logging` |
| Backup & Recovery | `features/backup_recovery` |

## Data & persistence

Two persistence layers, split by sensitivity:

- **`SecureStorageService`** (Android Keystore-backed, via
  `flutter_secure_storage`) — PIN hash/salt, biometric/passkey flags,
  device identity, DPC uninstall-protection preference. Credentials never
  touch the SQLite database.
- **`AppDatabase`** (`core/database/app_database.dart`, SQLite via
  `sqflite`) — every other feature module's structured state: locked apps
  and their mode, security policies and enabled flags, notification
  masking rules, protected-file metadata, the activity log (rolling
  500-entry retention), backup snapshots, and anti-theft events. Schema is
  created and seeded on first launch (`_onCreate`/`_seed`); `_onUpgrade` is
  the hook for future schema migrations as `_schemaVersion` increments.

All nine feature repositories read/write this database directly — nothing
is held in an in-memory list anymore. Toggling a lock, a policy, or a
notification rule persists immediately and survives an app restart. The
App Lock repository specifically merges **live** data (installed packages
from the native bridge, or a representative fallback set if the bridge is
unavailable) with **persisted** lock state from SQLite, so the app list
itself stays dynamic while what's locked stays durable.

Several repositories also cross-write into the Activity Log and Anti-Theft
tables as a side effect of their own actions — e.g. Auth logs every
unlock attempt and raises a real anti-theft event on lockout, Policy logs
every toggle, DPC logs provisioning requests — so those two modules
reflect genuine activity across the app rather than static seed data.

## Current state

All nine feature modules are functional against **persisted SQLite data**
with a full domain/data/presentation split:

- **Auth** — PIN setup/unlock, biometric hook, lockout backoff, every
  attempt logged to the activity log; lockout also raises an anti-theft event
- **App Lock** — per-app lock toggles persisted to SQLite, native bridge wired
- **Session** — expiring trust sessions (intentionally runtime-only, not
  persisted — a zero-trust session shouldn't survive a process restart)
- **Policy Engine** — toggleable security rules, persisted, each toggle logged
- **Anti-Theft** — persisted anomaly feed; fed by seed data plus real events
  from other modules (e.g. Auth lockouts)
- **DPC** — Device Owner status queried live; uninstall-protection
  preference persisted
- **Notification Privacy** — per-app masking rules (hide content / hide all /
  show-when-trusted), persisted, gated on Notification Listener access
- **File Protection** — encrypted vault metadata persisted, capacity usage
  computed from the database
- **Activity Logging** — persisted, filterable, category-tagged audit trail
  with rolling retention, written to by five other modules
- **Backup & Recovery** — persisted policy/config snapshots + cold-start
  recovery status (identity re-verification gate before restore)
- **Dashboard** — surfaces the above; **Settings** links out to all four
  privacy/protection/backup modules

The native Android bridge (`MethodChannelService`) is fully wired on the
Dart side; native Kotlin services are scaffolded with `TODO`s where real
enforcement logic (policy evaluation, signature verification, uninstall
blocking, notification re-posting, vault encryption) needs to be implemented.

PIN hashing uses a placeholder PBKDF2-SHA256 chain behind the `PinHasher`
interface — swap for a native Argon2id implementation without touching call
sites, per the FSD's "Argon2id PIN hashing" requirement.

## iOS support

AppLockX's Android enforcement model has **no direct iOS equivalent** —
Apple's sandboxing forbids enumerating other installed apps, detecting the
foreground app, reading another app's notifications, or blocking/uninstalling
apps without MDM enrollment. `core/platform/platform_capabilities.dart` is
the single source of truth for what's actually available per platform; UI
screens check it and show an explanatory state rather than silently
misbehaving.

| Capability | Android | iOS |
|---|---|---|
| Auth (PIN/biometric), secure storage, SQLite persistence | ✅ | ✅ same code, both cross-platform |
| Policy Engine, Activity Log, File Protection, Backup & Recovery | ✅ | ✅ same code — these are local preferences/data, not OS integrations |
| Per-app lock enforcement | ✅ AccessibilityService | ⚠️ only via Apple's Screen Time API (FamilyControls), gated on a special entitlement Apple grants per-app on request |
| Installed-app enumeration | ✅ PackageManager | ❌ not possible for any app |
| Notification content masking | ✅ NotificationListenerService | ❌ no API for reading another app's notifications |
| Uninstall protection / app suspension | ✅ DevicePolicyManager (Device Owner) | ❌ no consumer-app equivalent — requires actual MDM enrollment |
| Anti-tamper | ✅ APK signature hash check | ✅ jailbreak-detection heuristic (`JailbreakDetector.swift`) — a different threat model, not a direct equivalent |

`ios/Runner/SecurityBridge.swift` mirrors `MainActivity.kt`'s MethodChannel
surface so `MethodChannelService` needs no platform branching on the Dart
side, but several methods return `FlutterError(code: "UNSUPPORTED_PLATFORM")`
or a hardcoded `false`/`[]` where the Android capability has no iOS
counterpart. `isDeviceOwner`/`requestDeviceAdmin` are repurposed on iOS to
represent Screen Time (FamilyControls) authorization status — the closest
available concept to "elevated capability granted by the OS" — **not**
device ownership.

**Not implemented — requires Apple approval + more native code:**
the `com.apple.developer.family-controls` entitlement is commented out in
`Runner.entitlements` (Apple grants it case-by-case on request; an
unapproved app carrying it is rejected at review); the actual app picker
and shield enforcement need Apple's SwiftUI `FamilyActivityPicker` embedded
via `UIHostingController` and a `ManagedSettingsStore` — real work beyond
what a platform channel alone can wire up, since the picker returns opaque
`ApplicationToken`s with no bundle ID or name ever exposed to this app.

## Setup

```bash
flutter pub get
flutter run                 # Android
flutter run -d <ios-device> # iOS
```

Minimum Android target: API 26 (Oreo) recommended for DevicePolicyManager +
NotificationListenerService parity; set in `android/app/build.gradle`
(not included in this scaffold — generate via `flutter create .` in this
directory first if the platform folders need full Gradle wiring).

Minimum iOS target: iOS 16.0 (required for `AuthorizationCenter`'s
`.individual` Screen Time authorization type) — set in `ios/Podfile` /
Xcode project settings, also not generated by this scaffold.

## Next steps

1. Run `flutter create .` in this directory to generate the full Gradle/Xcode
   scaffolding for both platforms, then merge in the `android/` and `ios/`
   files here (package `com.applockx.app` / matching bundle ID).
2. Add a launcher icon/label lookup on the native Android side so
   `MethodChannelService.getInstalledPackages()` returns display names
   instead of `AppLockRepositoryImpl` deriving one from the package string.
3. Wire a real Argon2id implementation behind `PinHasher`.
4. Implement the vault encryption path in `FileProtectionRepositoryImpl`
   (AES-256-GCM, Keystore-derived key) and the notification re-posting logic
   in `AppLockNotificationListenerService`.
5. Wire `BackupRecoveryRepositoryImpl`'s snapshots to actually serialize the
   live policy/config state (currently records metadata only) and encrypt
   the export before it leaves the device.
6. Add `_onUpgrade` migration steps to `AppDatabase` as the schema evolves
   past `_schemaVersion = 1`.
7. Add a `SYSTEM_ALERT_WINDOW`-based overlay on Android so the lock
   challenge covers the target app instantly instead of relying on
   activity-switch timing (`AppLockAccessibilityService`'s documented gap).
8. iOS: request the `com.apple.developer.family-controls` entitlement from
   Apple, then embed `FamilyActivityPicker` via `UIHostingController` and
   wire `ManagedSettingsStore` shielding — the actual app-blocking
   implementation `SecurityBridge.swift` currently stubs out.
9. Fill in `SignatureVerifier.EXPECTED_SIGNATURE_SHA256` with the real
   release keystore's certificate hash before shipping an Android build.
