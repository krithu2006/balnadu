# Balnadu security checklist and remediation plan

## Phase 1 parent-security remediation — 28 October 2026

SEC-001–004 now have implemented mitigations verified by 42 focused tests; a separate controlled test reproduced SEC-004 against unchanged HEAD. Final analyzer/full-suite/build results are in the review summary. Physical Android acceptance remains pending (no attached device). Original checklist/evidence below is historical for these four IDs; other findings retain their prior status.

See [the current SEC-001–004 status](threat-model.md#phase-1-parent-security-remediation--28-october-2026) and `.codex-review/parent_security/package/VALIDATION_SUMMARY.json` for final evidence and residual limits. Original documentation-only evidence below is retained as history, superseded for these four IDs. No installation, data clear, signing/Firebase-rule change or release was performed.


Source verification date **2026-10-28**; HEAD `8bd154b` plus existing working-tree changes. This is documentation, not completed remediation. The canonical registry is [threat-model](threat-model.md); credential-specific findings are in [secrets](secrets.md). **13 records: 1 confirmed vulnerability, 5 weaknesses, 2 missing controls, 3 potential risks and 2 recommendations; highest supported severity MEDIUM.** No High/Critical exploit or live cloud exposure was established.

Status labels matter: `[x] VERIFIED IMPLEMENTED` means the named source control was verified, not that every platform/runtime outcome passed. `[ ] CONFIRMED GAP` is an established missing/ineffective control or test integration; `[ ] NEEDS VERIFICATION` preserves an external/runtime uncertainty. `N/A — NOT APPLICABLE` is backed by the actual inspected architecture. Existing test definitions and prior execution logs are not fresh tests in this task.

## Identity, authority and session controls

| Status | Component / evidence | Risk / priority | Next action and verification |
| --- | --- | --- | --- |
| [x] VERIFIED IMPLEMENTED | Firebase Google/email auth is actually called by `FirebaseAuthBackend` in `lib/services/auth_service.dart`; `lib/main.dart` wires it. | Account authentication, not local guardian-role proof. | Preserve provider/UID guards; verify intended providers/domains on synthetic accounts in an authorized environment (SEC-009). |
| [x] VERIFIED IMPLEMENTED | `AuthValidation` plus loading/duplicate guards in auth service/screens/dialogs. | Invalid UI inputs/duplicate submissions bounded. | Retain tests for blank/malformed email, password confirmation and async failures; do not infer backend rate controls. |
| [x] VERIFIED IMPLEMENTED | Password-provider checks and current-password reauthentication precede password change; UID rechecked (`AuthService.changePassword`, backend implementation). | Sensitive account change authority. | Preserve sequence; device/provider success and stale UID/error cases remain acceptance tasks. |
| [x] VERIFIED IMPLEMENTED | Friendly auth errors and conditional password-reset success (`AuthService.friendlyEmailError`, reset dialog). | Limits raw error/credential exposure. | Verify live provider privacy settings/delivery separately; do not expose account existence through new copy/logs. |
| [ ] CONFIRMED GAP | SEC-001: `FamilyDashboardScreen` body/actions do not gate on the cleared session flag. | MEDIUM, pre-production local authorization flaw. | Revalidate/relock content and service actions; lifecycle tests plus authorized unattended-dashboard reproduction. |
| [ ] CONFIRMED GAP | SEC-002: PIN verification is direct equality without retry policy; recovery cooldown is separate. | MEDIUM, local guessing. | Central non-destructive attempt/backoff policy and screen/process/reboot tests. |
| [ ] CONFIRMED GAP | SEC-003: `_importData` restores without parent PIN unlike `_confirmReset`. | MEDIUM, destructive authority parity. | Confirm guardian policy; require fresh authorization if protected and recheck operation owner; test child/PIN/async owner changes. |
| [x] VERIFIED IMPLEMENTED | Recovery answer normalization and three-attempt/30-second process-memory lockout (`ParentService.verifyRecoveryAnswerWithLimit`). | Existing mitigation, not a durable PIN throttle. | Preserve it; explicitly test/reset policy across process restart before making stronger claims. |
| [ ] NEEDS VERIFICATION | SEC-004: secure read failure clears PIN/recovery, enabled gate enters setup. | MEDIUM conditional recovery/authority risk. | Design explicit unavailable state; synthetic failure and authorized key-store/restore tests without clearing real credentials. |
| [x] VERIFIED IMPLEMENTED | UID/guest workspace isolation, session epochs and before/after repository guards (`CloudSyncService`, `AuthSessionCloudRepository`, `PreferencesAccountStore`). | Cross-account stale work bounded in current source/tests. | Preserve A/signout/B and guest recovery tests; confirm two-device behavior externally before claiming production assurance. |
| N/A — NOT APPLICABLE | Child/admin RBAC as a general role system is not implemented. `ProfileService` child IDs are local sibling identities. | Do not present profile switching as authenticated role separation. | Define requirements before introducing roles; keep cloud owner-UID authorization distinct from parent PIN. |

## Inputs, files, injection and browser policies

| Status | Component / evidence | Risk / priority | Next action and verification |
| --- | --- | --- | --- |
| [x] VERIFIED IMPLEMENTED | Backup byte caps/UTF-8/schema/version/allowlists/value bounds in Settings `_importData` and `BackupService.decodeAndValidate`. | Untrusted local-file parsing bounded; not a proof every malformed byte sequence is harmless. | Keep reject-before-write, known ID/page/score and credential-exclusion tests; fuzz only a local authorized fixture harness in a later task. |
| [x] VERIFIED IMPLEMENTED | Backup restore batches changes and attempts rollback (`BackupService._restore`, `_apply`). | Partial-write recovery is best effort, not guaranteed crash atomicity. | Verify injected write failures, interrupted apply and profile/account switches; preserve prior data during any future change. |
| [x] VERIFIED IMPLEMENTED | Avatar pick is explicit; bounded requested dimensions, controlled documents path, empty/error handling and fallback (`AvatarPhotoService`, `ProfileAvatar`). | Decoder/provider boundary remains. | Synthetic unusual-file/provider/permission cases on device; no real photo collection or arbitrary-path test against user files. |
| [x] VERIFIED IMPLEMENTED | Search is local matching; glossary escapes authored regex aliases; UI uses Flutter text. | No inspected SQL/HTML-query construction path. | Preserve escaping and data-vs-code separation if external content is introduced. |
| N/A — NOT APPLICABLE | SQL injection against an app SQL repository: none found; local store is SharedPreferences and cloud is Firestore SDK document access. | Do not invent a SQL endpoint. | Reassess if a database/query layer is added. |
| [ ] NEEDS VERIFICATION | Web host CSP/TLS/CORS/response headers and dependency/script policies are external; no custom cookie-authenticated API/HTML sink found. | Browser-origin compromise could expose local/account state; no XSS/CSRF exploit established. | Owner audits the actual host and SDK configuration; distinguish traditional CSRF (no custom cookie API here) from actual provider auth risks. Absence of a CSP meta tag is not proof of missing headers. |
| N/A — NOT APPLICABLE | App-defined webhook/file-upload server, reverse proxy, privileged admin REST or custom executable API. | Not found in current source/configuration. | Reassess when deployed infrastructure is added; do not send probes to unrelated services. |
| [x] VERIFIED IMPLEMENTED | External links are authored constants/constructed mail URIs; error fallback (`About`, Settings feedback). | Recipient/browser outside app control. | Do not add private content/untrusted redirects to URI/log fields; verify handlers with synthetic data. |

## Cloud database, API and abuse controls

| Status | Component / evidence | Risk / priority | Next action and verification |
| --- | --- | --- | --- |
| [x] VERIFIED IMPLEMENTED | Committed `firestore.rules` requires authenticated matching UID under `users/{uid}` and denies unmatched paths by default. | Source policy only; not deployed proof. | Preserve cross-UID restriction; add emulator A/B/unauthenticated/descendant tests and verify deployment (SEC-009). |
| [ ] CONFIRMED GAP | SEC-008: owner-recursive rules do not enforce intended collection/field/size/revision schema. | LOW, own-account corruption/arbitrary-subtree/storage exposure. | Review minimal server invariants and legitimate transactions; do not claim a cross-account flaw. |
| [x] VERIFIED IMPLEMENTED | `CloudAccountSnapshot.validate`, repository `_ids` and client 450 KiB child/max-five bounds; revision-checked transactions. | Normal-client integrity and bounded snapshots. | Keep malformed-read/no-write, conflicts and stale account tests; client validation cannot constrain a custom client. |
| [x] VERIFIED IMPLEMENTED | Portable cloud snapshots exclude parent credentials/tokens/local image bytes/paths; SDK token not in progression export. | Reduces secret/photo leakage. | Keep whitelist parity and exclusion tests before any schema extension. |
| [ ] NEEDS VERIFICATION | SEC-009: actual rules, provider policies, App Check enforcement, authorized domains, quotas, alerts and billing/abuse controls. | MEDIUM conditional external risk. | Owner review and authorized nonproduction/synthetic testing; no claim that live rules are open. App Check supplements, not replaces, auth/rules. |
| [ ] NEEDS VERIFICATION | SDK Auth rate limiting, email-enumeration privacy and remote reset/reauth behavior. | External mechanisms; no control credited merely because Firebase is installed. | Verify console/provider settings and minimal synthetic flows; don't conduct account enumeration/production attack testing. |
| [ ] NEEDS VERIFICATION | Fresh offline fonts and voice availability; Google Fonts runtime network and OS TTS network-eligible voice. | Privacy/offline dependency, not established exploit. | Owner reviews third-party data flow and on-device airplane-mode behavior; preserve bundled artwork and never promise all voices offline. |

## Secrets, encryption, local privacy and recovery

| Status | Component / evidence | Risk / priority | Next action and verification |
| --- | --- | --- | --- |
| [x] VERIFIED IMPLEMENTED | PIN/recovery use `FlutterSecureStorage`; legacy preference is removed only after secure migration success (`ParentService`). | Platform storage still requires runtime recovery assurance. | Preserve secure-store seams/tests; do not replace with plaintext prefs or read real key-store content. |
| [x] VERIFIED IMPLEMENTED | Secret/config exclusions in `.gitignore`; public Firebase options tracked intentionally; source scan found public configuration patterns only. | Ignore files don't erase previously tracked secrets; scan not exhaustive proof. | Review actual staged diff and sensitive filenames/history safely before commits; never print values. |
| [ ] NEEDS VERIFICATION | Complete machine/CI/hosting/key ownership and full Git-object historical credential audit not performed. | Unknown exposure, no verified private-secret leak. | Authorized owner audit if warranted; rotate only real exposed credentials, not public config merely for being visible. |
| [ ] CONFIRMED GAP | SEC-005: explicit OS backup/transfer rules absent for secure credentials and intended child data. | MEDIUM, recovery/retention strategy. | Owner chooses/tests rules and complete data recovery. Do not uninstall, clear storage or disable backup silently. |
| [x] VERIFIED IMPLEMENTED | Manual backup is a whitelisted active-child portable export, not registry/photos/credentials/control backup. | Useful recovery scope; incomplete for full install migration. | Label scope accurately; test all-family/custom-photo/PIN retention before signing migration. |
| [ ] NEEDS VERIFICATION | Platform-at-rest encryption, browser storage compromise, OS backup/device transfer, custom photo retention and provider-session storage. | Local/OS/origin boundaries not certified by Dart source. | Test supported devices/browser origin with synthetic data and approved backup procedures; don't claim app-level encryption of all preferences. |
| [ ] CONFIRMED GAP | SEC-010: unguarded selected/saved gallery metadata diagnostics. | LOW, personal path/name disclosure to diagnostics readers. | Redact/remove or debug-gate; inspect synthetic release logs and support-export policy. No actual child filename was collected. |
| [ ] NEEDS VERIFICATION | Log/monitoring access, retention and hosting/provider telemetry; no app remote collector found. | No claim that nobody outside app can access logs. | Minimize/sanitize sensitive events without logging passwords/tokens/child content for the audit. |
| [ ] NEEDS VERIFICATION | SEC-012 optional protected-backup/privacy messaging; currently plaintext JSON intentionally shared. | LOW recommendation, not a credential leak. | Owner privacy/recovery requirements, recipient review, and reviewed crypto/key recovery only if justified. |
| [ ] NEEDS VERIFICATION | Children's data retention, consent, account deletion/export coverage and external-processor commitments. | Product/privacy release requirements, not certified legal compliance. | Owner/legal/privacy review of actual fields/providers and user-facing promises; no real child records needed for initial review. |

## Android, dependency and release controls

| Status | Component / evidence | Risk / priority | Next action and verification |
| --- | --- | --- | --- |
| [x] VERIFIED IMPLEMENTED | Native `prepareShare` rejects unknown methods/args; OS-owned source, split refusal, cache replacement/failure cleanup and background queue (`MainActivity`, `InstalledApk`). | No arbitrary caller file path or public remote API found. | Preserve narrow contract; authorized receiver/provider/low-storage installation/update tests remain pending. |
| [x] VERIFIED IMPLEMENTED | Local notifications default off; consent checks, exact-alarm request/fallback and old-profile cancellation (`LocalNotificationService`). | Source mitigation, not delivery/permission proof. | Phone allow/deny/revoke/reboot/resume tests; no FCM backend claimed. |
| [ ] CONFIRMED GAP | SEC-011: Quiet Hours cached state lacks foreground time-boundary refresh. | LOW, scheduled-control reliability. | Next-boundary/time/lifecycle refresh with cleanup and overnight tests; no false daily/weekly hard-limit claim. |
| [ ] CONFIRMED GAP | SEC-006: release Gradle selects debug signing; current APK signature independently confirmed Android Debug. | MEDIUM production identity/update blocker. | Owner-approved signing strategy, protected key handling, version-code policy and data-safe installed update check. No automatic new key. |
| [ ] NEEDS VERIFICATION | SEC-007: local OAuth Android certificate entry differs from actual signer; live registrations unknown. | MEDIUM, sign-in availability/configuration. | Owner confirms provider package/fingerprints and tests intended artifact; do not say sign-in is proven broken. |
| [x] VERIFIED IMPLEMENTED | `pubspec.lock`, Gradle/plugin versions and known repositories pin/describe build inputs. | Reproducibility baseline, not vulnerability clearance. | Review dependency advisories/updates as a separately scoped task; no upgrades or external exploit scans performed here. |
| [ ] NEEDS VERIFICATION | Native plugin advisories, resolved transitive dependencies, build supply chain and remote CI/deployment stores. | Unknown external/dependency risk. | Version-specific primary advisory review/SBOM/provenance as appropriate; do not label every old version vulnerable. |
| [ ] NEEDS VERIFICATION | Android Back/16 KiB runtime/permissions/key-store/browser/iOS behaviors and installed update compatibility. | Static release success/alignment doesn't prove hardware security. | Consent before replacing an installation; use synthetic test data and a retention plan; no data clears/uninstall. |
| [ ] CONFIRMED GAP | Native `:app:testReleaseUnitTest` absent in recorded Oct27 Gradle invocation; no tests ran through it. | QA integration gap, SEC-013 recommendation; not app exploit. | Establish a supported routine test/CI path in an authorized code task, preserving existing four helper assertions. |
| N/A — NOT APPLICABLE | Current checked-in CI/admin/deployment server configuration | No `.github/`, server/Functions or Render/Catalyst config found; external dashboards remain unknown. | Reassess real hosting/release automation before production; don't invent absent infrastructure. |

## SEC-013 — Security regression integration

**Finding ID:** SEC-013. **Classification:** RECOMMENDATION. **Severity:** INFORMATIONAL. **Confidence:** High for inspected source/test/integration gaps.

**Evidence:** Existing tests in `test/auth/`, `test/cloud/`, `test/parent_service_test.dart`, `test/parent_pin_flow_test.dart` and `test/backup_service_test.dart` exercise important controls with fake SDK/storage/files. No committed Firebase emulator/rules harness was found. The Oct27 release audit's `NATIVE_GRADLE_TASK_FAILURE.json` records an absent unit-test task; `NATIVE_TEST_RESULT.json` separately records four unchanged helper tests passing via an isolated host JVM runner. No fresh tests were run in this documentation task.

**Affected location:** Security regression ownership, deployed-rule verification, parent lifecycle/action authorization, native helper build integration. **Existing mitigation:** Extensive Flutter/fake-backend tests and prior successful builds; UID recovery/whitelist/cancellation cases already exist. **Risk:** Source protections or fixes could regress without the relevant boundary being automatically exercised. This is not itself a demonstrated exploit or a claim all tests are missing. **Why it matters:** Passing unrelated tests cannot establish the specific security invariant or production provider policy.

**Recommended fix:** Add focused lifecycle/action and failure-state coverage for SEC-001–004, emulator ownership/schema tests, a maintained native-helper test path and explicitly separate physical/external acceptance. No blanket full-suite reruns or weakened assertions to make counts look better. **Verification needed:** Demonstrate the tests fail for the relevant unsafe case and pass after an authorized narrow fix; record commands/artifact identities and skips. **Remediation priority:** Pre-production security test plan; routine integration improvement rather than an emergency vulnerability patch.

## Prioritized work plan — proposals only

1. **Immediate security/release blockers:** Correct SEC-001 parent authority and align the intended destructive-operation policy (SEC-003); design PIN retry protection (SEC-002). Resolve production signing/update/data-retention ownership (SEC-006/005). No credential rotation, key creation or source fix is authorized by this document.
2. **Pre-production requirements:** Deliberate unavailable-secure-store recovery (SEC-004); owner OAuth/deployed-rule/provider review (SEC-007/009); applicable Firestore path/schema hardening (SEC-008); synthetic profile/photo/PIN backup/restore and compatible update tests. Keep offline story assets and existing user data intact.
3. **Medium-term improvements:** Minimize personal diagnostics (SEC-010), reliable foreground schedule updates (SEC-011), accurate backup privacy/scope messaging (SEC-012), keyboard/focus/contrast/reduced-motion follow-ups in [Design](../Design.md), and maintained security regression execution (SEC-013).
4. **Long-term hardening:** Risk-based provider abuse controls, dependency/advisory provenance, retention/account-lifecycle policies and optional protected backup with reviewed key recovery. These remain recommendations, not fictitious implemented controls or automatic vulnerabilities.
5. **Verification-only tasks:** Actual device/browser/host behavior, console registration/rules, OS backup and key-store state, provider session privacy/rate controls, phone/tablet TalkBack/performance, signed update and receiver sharing. Request explicit installation/replacement permission; never use real child data unnecessarily.

## Evidence freshness and completion criteria

The **27 October 2026** release audit records analyzer success, 1,498 passing Flutter tests/333 existing opt-in visual skips/zero failures, Web and universal APK release success, ARM64-targeted size investigation, `git diff --check` success, and four isolated JVM helper passes. Its native Gradle task attempt failed before executing tests. Those are historical results at the recorded artifact/source state, not new checks or physical acceptance in this task. The current source/artifact preservation comparison and read-only signature/config checks are documented in [Memory](../Memory.md).

Before claiming remediation, update the affected source/tests in a separately authorized task, keep existing work, record precise before/after evidence, revalidate these findings and synchronize all four security files. A checkbox must not move to VERIFIED IMPLEMENTED merely because a dependency offers the feature, a UI is hidden, a recommendation was written, or an unrelated build passes.

## Phase 1 final validation results

Analyzer: 0 issues. Full suite: **1528 passed, 333 existing visual skips, 0 failures**. Focused security suite: **42 passed**, included in the full total; separate unchanged-HEAD SEC-004 reproduction: **1 passed**. Web and Android APK release builds passed; git diff --check passed. Physical Android remains **pending** (no attached device). Exact logs/source hashes are in `.codex-review/parent_security/package/VALIDATION_SUMMARY.json`. No commit, push, deployment, installation, user-data clear or signing/Firebase-rule change occurred.
