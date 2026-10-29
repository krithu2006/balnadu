# Secrets, credentials and sensitive-data handling

## Phase 1 parent-security remediation — 28 October 2026

Credential reads now publish only after successful secure read/migration. Fresh, available, unavailable and migrationRequired states prevent read/plugin failures becoming first-time setup. A local secure attempt record and nonsecret configured marker are excluded from portable/cloud schemas. Existing PIN/recovery keys remain; no real store was accessed or cleared. Permanent lost-key recovery is still SEC-005 owner/device work.

See [the current SEC-001–004 status](threat-model.md#phase-1-parent-security-remediation--28-october-2026) and `.codex-review/parent_security/package/VALIDATION_SUMMARY.json` for final evidence and residual limits. Original documentation-only evidence below is retained as history, superseded for these four IDs. No installation, data clear, signing/Firebase-rule change or release was performed.


Last verified **2026-10-28**, current dirty working tree at HEAD `8bd154b`. No credential value, token fragment, private key, PIN/recovery value, child record or environment value is reproduced here. Canonical finding IDs/classification counts are in [threat-model](threat-model.md). Scope is current source/configuration, safe filename/history metadata, dependency documentation and a read-only APK signature check; not live provider/secure-store contents.

## What is a secret here

| Type / expected location | Current implementation / handling | Evidence / limit |
| --- | --- | --- |
| Parent PIN, recovery question/answer | `ParentService` uses `DeviceParentSecretStore` / `FlutterSecureStorage`; only normalized in-memory comparison material in app services. | SOURCE: `lib/services/parent_service.dart`, `_secureKey*`, `configurePin`, `_loadSecrets`. Store **key names** are identifiers, not actual credentials. Secure-store contents were not read. |
| Legacy parent PIN | A previous preference key is migrated; removed only after secure write succeeds, retained on migration write failure. | SOURCE: `_loadSecrets:330–341`. This compatibility residue is not evidence every current install still has plaintext credentials. Verify migration with synthetic data. |
| Firebase/Google session credentials | Provider SDK manages persistence; Google ID token transiently creates a Firebase credential. Password fields pass to SDK/reauth and are not placed in application preference/cloud/backup fields. | SOURCE: `lib/services/auth_service.dart`, `FirebaseAuthBackend`, `changePassword`; `auth_session_cloud_repository.dart`. Provider internals/session persistence are a visibility boundary. |
| Firebase client options | `lib/firebase_options.dart` is tracked and bundled; ignored `android/app/google-services.json` exists locally; checked-in `client/main.dart.js` contains client configuration. | Public project/app IDs, OAuth client IDs and Firebase client API configuration are **not** Admin/service-account private credentials. Security depends on auth/rules and applicable API restrictions; do not rotate merely because this intended client config is visible. Values deliberately omitted. See the official [Firebase API-key guidance](https://firebase.google.com/docs/projects/api-keys), checked 2026-10-28; actual restrictions remain externally unverified. |
| Production signing credentials | No repository `android/key.properties` was present. Current release configuration selects the existing debug signing configuration. | CONFIG: `android/app/build.gradle.kts`, release block; SEC-006. No key store was opened/generated/copied or password requested. Future production credentials belong in approved excluded/secret-store paths. |
| Environment / server secrets | No `.env` / `.env.local` or service-account private-key pattern was found in the scoped current scan. No checked-in custom server or CI secret-loading path was discovered. | Relevant environment-variable **names/presence only** were inspected, no values. This is not a full machine/keychain/history secret audit. |
| Child names/progress/photos | Local preferences/workspaces and documents directory; portable backup/cloud includes selected identity/activity data but excludes credentials and device photos. | SOURCE: `backup_service.dart`, `cloud_account_snapshot.dart`, `cloud_local_store.dart`, `avatar_photo_service.dart`. This data is private even where it is not an authentication secret. |

## Safe search, tracking and history evidence

A read-only content-pattern scan examined **477 current text files**, including source, tests, manifests and checked-in Web output. The only matched credential-like category was public Firebase client API configuration in `lib/firebase_options.dart`, `client/main.dart.js`, and local ignored `android/app/google-services.json`. No matched value was printed or copied. Private-key blocks, service-account private-key fields, GitHub/AWS credential formats and credential-bearing URL patterns did not match in that scoped scan. Pattern absence does **not** prove all private credentials are absent, nor classify public client options as secrets.

`.gitignore` excludes environment files, native Google service configuration, `android/key.properties`, the named upload keystore and review/build output. `lib/firebase_options.dart` remains intentionally tracked. An ignore pattern does not remove an already-tracked secret. `git log --all` for expected secret-bearing filenames found history for Firebase options, not a known private signing/env/service-account file. The inspected history metadata includes `c9571e3` and `e3c0293`; no historical values were displayed. No exhaustive all-object secret scan, history rewrite or remote repository inspection was performed. A full historical audit is a future authorized task if exposure is suspected.

No `.github/` pipeline or current Render/Catalyst deployment configuration was found. A legacy `.gitignore` comment about Catalyst is not proof of a present backend or live deployment. External CI/hosting secret stores and Firebase/Google consoles remain unknown.

## Exposure, error and logging boundaries

Auth errors are mapped to localized generic/provider-aware messages (`AuthService.friendlyEmailError`, `friendlyError`). Password reset success is conditional and cannot establish account existence or email delivery; the old auth-polish report's console privacy assertion is not independently verified. Current-password reauthentication protects password changes; SDK support alone would not prove that control, but current calls do.

App-owned backup/cloud allowlists exclude parent secrets, OAuth/Firebase tokens, local photo paths and arbitrary preferences. Device-only workspace/checkpoint storage is broader than portable backup and is not claimed encrypted by the app; it remains subject to the local OS/browser threat model. No server logging/telemetry ingestion was found in app code. Gallery metadata and some plugin/error `debugPrint` calls exist. Review errors for personal paths before forwarding logs; do not claim auth passwords/tokens are logged without evidence.

## SEC-005 — Android backup and secure-storage recovery

**Finding ID:** SEC-005. **Classification:** SECURITY WEAKNESS. **Severity:** MEDIUM. **Confidence:** High for missing explicit policy; restore impact requires RUNTIME verification.

**Evidence:** CONFIG: `android/app/src/main/AndroidManifest.xml`, `<application>`, sets no `allowBackup`, `fullBackupContent` or `dataExtractionRules`. A read-only check of the current APK's binary manifest also found none of those attribute names. SOURCE: `ParentService` uses default `FlutterSecureStorage`; resolved dependency `flutter_secure_storage` 11.2.0 README's Android Auto Backup section warns about restored encrypted preferences without portable key material. Prior `.codex-review/android_release_readiness/ANDROID_COMPATIBILITY_REPORT.md` corroborates the merged-manifest inspection; current APK identity remains unchanged.

**Affected location:** OS backup/device transfer, parent credential store, profile/photo/recovery expectations. **Existing mitigation:** Platform secure storage; explicit portable-export exclusions; legacy migration retains old value on secure-write failure. **Risk:** OS backup/transfer can restore storage without corresponding usable key-store material, while the manual export does not recover the entire family/profile/photo/credential state. Actual data loss or attacker control was not demonstrated. **Why it matters:** OS backup policy and the app's explicit export whitelist are independent recovery mechanisms; SEC-004 can compound an unreadable credential state.

**Recommended fix:** Make an owner-approved Android-version-aware backup/transfer policy that excludes nonportable credential material while retaining intended data, or document/test a complete alternative recovery plan. Do not blanket-disable backup, clear keys or uninstall as an automatic fix. **Verification needed:** Synthetic-device backup/transfer/restore, profile/photo retention, PIN recovery and startup behavior, including modern device-to-device transfer. **Remediation priority:** Pre-production data-retention gate. Android's defaults and transfer caveats are documented in [Auto Backup](https://developer.android.com/identity/data/autobackup); deployed behavior still requires testing.

## SEC-006 — Release signing identity

**Finding ID:** SEC-006. **Classification:** SECURITY WEAKNESS. **Severity:** MEDIUM. **Confidence:** High, CONFIG and current artifact verification.

**Evidence:** `android/app/build.gradle.kts`, `buildTypes.release.signingConfig`, selects `signingConfigs.getByName("debug")`. A fresh read-only `apksigner verify` of the existing `build/app/outputs/flutter-apk/app-release.apk` succeeded and identified an Android Debug certificate. No key material was read. The release/AOT app is not thereby a debug-mode runtime; prior measured `debuggable=false` remains distinct from signing identity.

**Affected location:** Distribution authenticity, production key ownership and in-place update continuity. **Existing mitigation:** APK signature verifies, stable package `com.balnadu.app`, existing review artifact preserved. **Risk:** Debug identity is unsuitable as the long-term production signing/recovery strategy; replacing it with an unrelated key may prevent ordinary in-place updates and strand local data. This does not prove an attacker owns the key, has distributed a malicious APK, or can remotely execute code. **Why it matters:** App trust and retained sandbox data depend on a compatible signing/update plan.

**Recommended fix:** Owner approval for long-term signing/distribution ownership, protected credential storage, reproducible certificate verification and an installed-user transition plan. Never publish a key/password, silently generate/replace a key, or recommend uninstalling without complete retention/recovery evidence. **Verification needed:** Compare a consenting test installation's package/version/certificate before an authorized update, plus secure key ownership/recovery and release version policy. **Remediation priority:** Production distribution blocker; controlled physical review can use the identified existing artifact. See [Android app signing](https://developer.android.com/studio/publish/app-signing).

## SEC-007 — OAuth signing alignment

**Finding ID:** SEC-007. **Classification:** POTENTIAL RISK — REQUIRES VERIFICATION. **Severity:** MEDIUM. **Confidence:** High for local mismatch; unknown for live registration/outcome.

**Evidence:** A value-suppressed comparison of local `android/app/google-services.json` Android OAuth certificate entry for the current package with the current APK signer did not match. Current `AuthService.signInWithGoogle` calls `FirebaseAuthBackend.signIn` in `lib/services/auth_service.dart` for Google/Firebase identity. Neither fingerprint nor client identifier needs to be copied into this knowledge base.

**Affected location:** Android Google sign-in and future production signing registrations. **Existing mitigation:** SDK flows, generic configuration errors, guest mode and local/offline progress. **Risk:** Registration/configuration divergence may prevent sign-in on a distribution artifact. The local file cannot prove all fingerprints currently registered at the provider, so this is not a confirmed broken-login or authentication-bypass finding. **Why it matters:** Successful compilation/signature verification does not establish OAuth provider registration.

**Recommended fix:** Owner verifies package, authorized fingerprints and provider client configuration for each intended signing/distribution identity; refresh local configuration only under an authorized implementation task. **Verification needed:** External-console inspection and authorized synthetic-account sign-in on the intended signed artifact. **Remediation priority:** Pre-production integration verification, coordinated with SEC-006.

## SEC-010 — Gallery metadata logging

**Finding ID:** SEC-010. **Classification:** SECURITY WEAKNESS. **Severity:** LOW. **Confidence:** High for emitted data path; actual log access/collection is RUNTIME-dependent.

**Evidence:** SOURCE: `lib/services/avatar_photo_service.dart`, `pickFromGallery` and `_persist` (`:78–105`), call `debugPrint` with picked path/name and saved photo path/length without a debug-build guard. The installed Flutter foundation `print.dart` explicitly documents that `debugPrint` can log in release mode; its name is not a release-data suppression mechanism.

**Affected location:** Avatar picker/persistence logs and plugin/error diagnostics. **Existing mitigation:** No photo bytes, PIN, password or token logged by these statements; storage is app-owned; no remote log collector was found. **Risk:** A person/tool with access to device/browser diagnostics or an exported support log may see personal filenames and local paths. No world-readable log, remote exfiltration or actual child filename was inspected. **Why it matters:** Child-related metadata may be sensitive even without image contents.

**Recommended fix:** Remove/redact personal path/name diagnostics or guard nonessential diagnostics appropriately; sanitize provider errors before support collection and define retention/access. **Verification needed:** Source regression checks and synthetic-photo release log inspection on an authorized device, without collecting real photos. **Remediation priority:** Low-cost pre-production privacy hardening in a separate code task.

## SEC-012 — Portable backup privacy

**Finding ID:** SEC-012. **Classification:** RECOMMENDATION. **Severity:** LOW. **Confidence:** High for plaintext export; no exposure incident established.

**Evidence:** SOURCE: `lib/services/backup_service.dart`, `createBackup`, `writeTemporaryBackup`, `decodeAndValidate`; Settings `_exportData`/`_importData`. Export is readable versioned JSON shared/saved through user-chosen handlers and contains child display name, quiz/activity/progression data and preferences. It intentionally excludes credentials, device-photo data and parent controls.

**Affected location:** Backup recipient/storage and support sharing. **Existing mitigation:** User action, portable allowlist, controlled temporary filename and validation/confirmation on import. **Risk:** An unintended recipient or insecure storage of a chosen export can disclose included personal activity. There is no evidence exports were actually leaked; editable educational scores are not a server-integrity exploit. **Why it matters:** Secret exclusion is valuable but does not make the remaining child data public.

**Recommended fix:** Clear privacy/recovery-scope messaging and, if product needs justify it, a reviewed optional protected-backup format/key-recovery design. Do not add homemade crypto, claim a MAC currently exists, or weaken validation. **Verification needed:** Owner requirements and synthetic-recipient/export/restore review; verify any future encrypted format independently. **Remediation priority:** Medium-term privacy/product improvement; not a demonstrated vulnerability.

## Rotation and containment decisions

No actual private credential exposure was established in this scoped inspection, so automatic rotation/revocation is not justified. If a real secret is later found, record only type/path/tracking status, stop copying it, restrict access, coordinate owner revocation/rotation and examine history/artifact exposure under authorization. Client API configuration may need API restrictions/provider checks, but visibility alone is not a private-key leak. Do not rewrite Git history, rotate certificates or change live provider settings during a documentation task.

Future guardrails: keep secret values out of source/docs/logs; use approved excluded local/CI secret stores; preserve SDK session boundaries and backup allowlists; verify staged content before commits; maintain signing recovery without coupling credentials to public client configuration. These are recommendations unless current implementation evidence explicitly establishes enforcement.

## SEC-007 local configuration revalidation — 29 October 2026

The current owner-supplied `android/app/google-services.json` belongs to the existing project and `com.balnadu.app`. Unlike the historical file audited above, it now contains an Android OAuth client matching the fresh Gradle signing-report SHA-1; the older Android client is also retained. The Web OAuth client is present. No local configuration replacement, console edit, credential/key creation or signing change was performed in the redesign. APK/resource verification and exact public certificate fingerprints are in the authentication review package. Local SHA-1 alignment supersedes the earlier local-mismatch observation; live provider/client existence, registered SHA-256 and physical authentication are still unverified. SEC-007's external verification gate remains open.

The final APK audit additionally confirmed a release-only Google OAuth resource-shrinking defect: the app's `android/app/src/main/res/raw/keep.xml` overrides the plugin keep file and omitted `default_web_client_id`. Generated XML contained the value but the pre-fix release resource table did not. The app keep list now retains it alongside the existing launcher/notification resources. A focused regression fails before the keep-list change; final resource-table verification is recorded in the review package. Dart SDK flow, keys, Firebase configuration and user data were not changed. This is a confirmed local packaging fix, separate from physical sign-in and external provider acceptance.
