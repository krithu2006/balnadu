# Balnadu threat model

## Phase 1 parent-security remediation — 28 October 2026

This addendum supersedes the original documentation-only SEC-001–004 status below; historical findings/evidence are retained. Current source is uncommitted on main at a5e1f57. ParentService enforces live setter authority, asynchronous persisted PIN delays (third failure 30s, then 60/120/300s), explicit unavailable/migration credential states and target/session epochs. Family Dashboard relocks in its existing reactive body. Settings restore and ProgressService reset require configured-PIN authority and current target. LocalMutationLock serializes destructive writes with profile/workspace switches; main.dart binds account changes to parent-session revocation.

Focused automated evidence: **42 passed** in `.codex-review/parent_security/logs/security_tests_verified.log`; committed-baseline SEC-004 fault reproduction: **1 passed** separately. Full analyzer/suite/build results are recorded in `.codex-review/parent_security/package/VALIDATION_SUMMARY.json` after completion. Physical Android verification is **pending**: adb reports no attached device. No app installation, data clear, commit, push, deployment, signing or Firebase-rule change.

Residual limits: local wall-clock deadlines can expire on a forward clock jump; backward changes impose a bounded delay. No root/storage-reset tamper resistance; recovery cooldown remains in memory. SharedPreferences rollback is best effort, not process-death atomicity. Permanently lost secure-store keys need owner-approved non-destructive recovery/device testing (SEC-005). Existing credential configuration remains a multi-key storage workflow. No hardware exploit or physical validation is claimed. See the four SEC reports and physical checklist in the review package for exact changes/tests.


Last verified: **2026-10-28**, against working-tree HEAD `8bd154bfdc562b03e81d764cbe694fc02f39bd5f` **plus the pre-existing uncommitted changes**. This was a source-led, read-only investigation; no live attack, Firebase request, device exploit, build or test run was performed. Only the ten requested brain documents were authorized for writing. See [Architecture](../Architecture.md) for component/data-flow detail and [Memory](../Memory.md) for evidence freshness.

## Evidence and severity

Evidence labels used throughout these four documents:

- **SOURCE** — verified from the current source, including control flow; this does not mean exercised on hardware.
- **TEST** — an existing test/assertion was inspected; execution is only claimed when an identified prior log records it.
- **CONFIG** — verified from current build/configuration or the existing APK inspected without rebuilding.
- **DOCUMENTED** — an existing report describes it; corroboration and date are stated.
- **INFERENCE** — a conclusion from the architecture with its preconditions stated.
- **RUNTIME / EXTERNAL** — requires device/browser observation or owner access to provider/hosting configuration.

Severity considers actual reachability, required local/account access, complexity, interaction, child-data sensitivity, impact and existing mitigation. **CRITICAL** would require demonstrated broad severe compromise; **HIGH**, a practical severe unauthorized impact; **MEDIUM**, a bounded authorization/recovery risk with meaningful preconditions; **LOW**, limited privacy/integrity/reliability exposure; **INFORMATIONAL**, an engineering recommendation without an established exploit. Confidence and severity are separate. No Critical or High issue was established.

| Classification | Count | Meaning in this assessment |
| --- | ---: | --- |
| CONFIRMED VULNERABILITY | 1 | An established local authorization flaw, SEC-001; source-confirmed, not a claimed device exploitation. |
| SECURITY WEAKNESS | 5 | SEC-005, SEC-006, SEC-008, SEC-010, SEC-011. |
| MISSING CONTROL | 2 | SEC-002, SEC-003 in implemented parent-sensitive workflows. |
| POTENTIAL RISK — REQUIRES VERIFICATION | 3 | SEC-004, SEC-007, SEC-009; essential runtime/external state is unavailable. |
| RECOMMENDATION | 2 | SEC-012 and SEC-013; not additional vulnerabilities. |

Each ID has one canonical detailed record below, in [secrets](secrets.md), or in [security-checklist](security-checklist.md#sec-013--security-regression-integration). The inventory/checklist cross-reference these IDs rather than multiplying findings.

## Scope, components and assumptions

In scope: production Flutter/GetX UI and services, child/profile/workspace persistence, parent PIN/recovery, imported/exported files, directly used Firebase Auth/Firestore SDKs and committed rules, native APK-sharing channel, notifications, platform configuration, Web entry files and checked-in `client/` artifact, dependency manifests, source/history metadata, and prior release evidence. `lib/main.dart` wires the actual services; there is no inferred custom API server.

External dependencies: Firebase identity/database service and its deployed policy; Google identity; platform secure storage, pickers, notification/TTS engines, sharing recipients and OS sandbox; Google Fonts runtime font downloads; Web origin/TLS/response headers. Their internal controls and live configuration were not audited. No external production records were read. A dependency being installed is not proof its optional security feature is enabled.

Development-only: `lib/main_motion_lab.dart` and `lib/dev/motion_lab/`; review/export tools and historical reports are not public app endpoints. Desktop/iOS scaffolding is present, but release/runtime acceptance is not established for all platforms. Live hosting, Firebase rules deployment, API restrictions, billing/abuse settings and account ownership require external verification. No server, admin API, webhook or CI/CD configuration was found in the current source tree; see [attack-surface applicability](attack-surface.md#applicability-of-required-categories).

## Assets and actors

| Asset | Actual owner/source of truth | Exposure boundary |
| --- | --- | --- |
| Child identity and activity | `ProfileService`, `ProgressService`, `LocalProfile`, profile-scoped SharedPreferences | Local shared-device UI, OS/browser storage, portable backup and the owning Firebase account. |
| Parent controls and PIN/recovery | `ParentService`: controls in preferences; PIN/recovery in `ParentSecretStore` | PIN is device-level, not a Firebase role/token or per-child login. |
| Account/session | `AuthService`, `FirebaseAuthBackend`; session persistence belongs to Firebase SDK | Raw Google ID token is transiently exchanged for a Firebase credential; no custom token preference store was found. |
| Cloud snapshots | `users/{uid}/metadata/main` and `users/{uid}/children/{profileId}` | Owner UID boundary; client validators and revision transactions preserve local state. |
| Avatar gallery photos | App documents `avatars/`, referenced by local profile/progress | Local files; bytes/device paths are excluded from portable cloud/backup payloads. |
| Portable backup | Version-1 JSON for the active child's whitelisted progress/preferences/theme/language | Explicit picker/share recipient; not a whole-family/credential/photo recovery image. |
| Distribution identity | Android package and signing certificate | Installed update compatibility and recipient trust; no signing key was opened or changed. |
| Stories/artwork | Compiled Dart metadata and bundled assets | Trusted authored content, not a public upload or content-management API. |

Relevant actors are a child using an unlocked app, a parent/guardian, another local device/browser user, a malicious backup provider/recipient, a compromised authenticated account, an unauthenticated network client, an external service operator, and a third-party app participating in picker/share/intent flows. They do **not** automatically have sandbox file access, another Firebase UID, a parent PIN, or direct access to a Flutter MethodChannel. Rooted devices, malicious OS/keyloggers and compromised hosting can exceed the app's trust model; their existence is not evidence they are present.

## Trust boundaries

```mermaid
flowchart LR
  C[Child / local user] --> UI[Flutter UI]
  P[Guardian PIN entry] --> PG[Parent gate]
  PG --> D[Family dashboard]
  UI --> S[GetX services]
  D --> PS[ParentService]
  PS --> SS[Platform secure storage]
  S --> LP[Profile-scoped preferences / UID workspaces]
  F[Selected backup file] --> V[Size + schema + value validator]
  V --> CONF[Overwrite confirmation]
  CONF --> S
  S --> A[Firebase Auth SDK]
  S --> SY[Cloud coordinator + session guards]
  SY --> FS[Firestore transaction]
  A --> FS
  FS --> RULE[Deployed UID ownership policy: verification pending]
  UI --> N[Platform plugins / narrow native channel]
  N --> OS[OS pickers, shares, notifications, TTS]
```

The child-to-parent boundary, file-to-model boundary, local UID-workspace boundary, app-to-SDK/cloud boundary, browser-origin boundary and app-to-OS boundary are different controls. Local child IDs are deliberate sibling identities, not authenticated principals. A disabled button or hidden sync panel is not server authorization. The committed Firestore rules enforce ownership if deployed; local schema validation and session epochs do not replace those rules.

## Existing protections established first

- Firebase sign-in uses SDK providers; password changes require provider-aware current-password reauthentication and UID rechecks. Errors are mapped to localized copy rather than returning raw credentials/provider exceptions (`lib/services/auth_service.dart`, `AuthValidation`, `AuthSessionCloudRepository`).
- Guest/UID workspaces, operation epochs and before/after UID guards prevent delayed account work from being applied to the next account. Cloud writes use revision compare-and-swap transactions, bounded children and validated portable payloads; restore has checkpoint/rollback behavior (`cloud_sync_service.dart`, `cloud_local_store.dart`, `cloud_progress_repository.dart`, `cloud_account_snapshot.dart`). These are inspected protections, not proof of deployed rules or multi-device success.
- PIN/recovery format validation and platform secure storage exist. Legacy PIN is removed only after a secure write succeeds. Recovery has a three-attempt/30-second process-memory cooldown. Dashboard sessions are deliberately cleared on background/disposal, though SEC-001 shows why that alone is insufficient.
- File import checks reported and actual byte length against 5 MiB, UTF-8/JSON/version/field/type/enum/date/story/page/score bounds, then asks before overwrite. Unknown credential/path/control fields are rejected; rollback is best-effort (`BackupService`, Settings `_importData`).
- Native sharing accepts no caller file path, rejects arguments/split installs and failed/stale copies, uses app-owned cache and generic errors (`MainActivity.configureFlutterEngine`, `InstalledApk.prepare`). There is no demonstrated arbitrary-file or command-execution endpoint.
- Photos are user-picked, requested at bounded dimensions, stored under generated app-owned names, and excluded from portable sync. Notifications require explicit settings/OS consent and use local scheduling, not a discovered push-server integration.

## Prioritized finding registry

| ID | Classification | Severity | Scope / canonical detail |
| --- | --- | --- | --- |
| SEC-001 | CONFIRMED VULNERABILITY | MEDIUM | Mounted parent dashboard ignores expired session; below. |
| SEC-002 | MISSING CONTROL | MEDIUM | PIN verification lacks retry policy; below. |
| SEC-003 | MISSING CONTROL | MEDIUM | Destructive import lacks parent-auth parity with reset; below. |
| SEC-004 | POTENTIAL RISK — REQUIRES VERIFICATION | MEDIUM | Secure-store read failure becomes unconfigured-PIN setup; below. |
| SEC-005 | SECURITY WEAKNESS | MEDIUM | Explicit OS backup/secure-storage recovery policy absent; [secrets](secrets.md#sec-005--android-backup-and-secure-storage-recovery). |
| SEC-006 | SECURITY WEAKNESS | MEDIUM | Review release uses debug signing; [secrets](secrets.md#sec-006--release-signing-identity). |
| SEC-007 | POTENTIAL RISK — REQUIRES VERIFICATION | MEDIUM | Local OAuth certificate alignment; [secrets](secrets.md#sec-007--oauth-signing-alignment). |
| SEC-008 | SECURITY WEAKNESS | LOW | Owner subtree has no server schema/path restrictions; below. |
| SEC-009 | POTENTIAL RISK — REQUIRES VERIFICATION | MEDIUM | Actual deployed cloud enforcement/abuse configuration unknown; below. |
| SEC-010 | SECURITY WEAKNESS | LOW | Selected/saved photo metadata logs; [secrets](secrets.md#sec-010--gallery-metadata-logging). |
| SEC-011 | SECURITY WEAKNESS | LOW | Quiet Hours does not refresh at a foreground time boundary; below. |
| SEC-012 | RECOMMENDATION | LOW | Portable-backup privacy handling; [secrets](secrets.md#sec-012--portable-backup-privacy). |
| SEC-013 | RECOMMENDATION | INFORMATIONAL | Security regression/rules/native integration; [checklist](security-checklist.md#sec-013--security-regression-integration). |

## SEC-001 — Expired dashboard session is not enforced

**Current status:** mitigated in source with focused automated regression evidence; physical Android acceptance pending. Original finding/evidence follows for history; see Phase 1 addendum above.

**Finding ID:** SEC-001. **Classification:** CONFIRMED VULNERABILITY. **Severity:** MEDIUM. **Confidence:** High for the source control-flow flaw; device reproduction pending.

**Evidence:** SOURCE: `lib/services/parent_service.dart:291–300` clears `dashboardSessionAuthenticated` on inactive/paused/detached. `lib/screens/parent_gate_screen.dart:22–44` checks it only when entering and replaces the gate with the dashboard. `lib/screens/family_dashboard_screen.dart:44–69` does not subscribe to/authenticate that flag; control callbacks at `:150–185` remain wired. `_DashboardSessionBoundary` at `:558–578` clears on disposal but never gates its child.

**Affected location:** Mounted `FamilyDashboardScreen`, its parent-setting callbacks and `ParentService` setter boundary. **Existing mitigation:** PIN gate on entry, explicit lifecycle invalidation and disposal cleanup. **Risk:** After a guardian unlocks the dashboard and the app backgrounds/resumes, another local user can continue using the still-mounted parent controls without a new PIN. No remote access, initial PIN bypass or cross-account data access is claimed. **Why it matters:** The intended session-expiry state does not revoke access to the protected operation.

**Recommended fix:** In a separately authorized change, bind protected content/actions to live authorization, relock/redirect on expiry, and reject stale actions at a service/capability boundary. **Verification needed:** Widget lifecycle tests and an authorized phone test: expire an already-open dashboard and confirm no protected mutation precedes fresh authentication. **Remediation priority:** Pre-production parent-authorization correction.

## SEC-002 — No PIN attempt throttling

**Current status:** mitigated in source with focused automated regression evidence; physical Android acceptance pending. Original finding/evidence follows for history; see Phase 1 addendum above.

**Finding ID:** SEC-002. **Classification:** MISSING CONTROL. **Severity:** MEDIUM. **Confidence:** High, SOURCE.

**Evidence:** `ParentService.verifyPin` at `lib/services/parent_service.dart:150` performs direct equality. `_PinUnlockScreenState._verify` at `lib/screens/parent_gate_screen.dart:143–170` clears digits and accepts another attempt after failure. The recovery-answer cooldown in `ParentService.verifyRecoveryAnswerWithLimit` is separate and does not guard PIN attempts.

**Affected location:** Local four-digit parent unlock and reset flows using `PinUnlockScreen`. **Existing mitigation:** Exactly-four-digit format, masked input, secure-store persistence, and a separate recovery cooldown. **Risk:** A user with sustained access to the unlocked app can make repeated PIN guesses; the key space is bounded. No network brute-force surface was found. **Why it matters:** Secure storage protects at-rest material but does not throttle the UI oracle.

**Recommended fix:** A central attempt/backoff policy that covers all PIN verification owners, survives simple screen reopening and has an explicit process/reboot policy; avoid destructive lockout. **Verification needed:** Incorrect/correct PIN, cooldown, route reopen, process restart and clock-change cases, preserving legitimate recovery. **Remediation priority:** Pre-production, alongside SEC-001.

## SEC-003 — Restore lacks parent-auth parity

**Current status:** mitigated in source with focused automated regression evidence; physical Android acceptance pending. Original finding/evidence follows for history; see Phase 1 addendum above.

**Finding ID:** SEC-003. **Classification:** MISSING CONTROL. **Severity:** MEDIUM. **Confidence:** High for reachability; guardian-policy scope should be confirmed with the product owner.

**Evidence:** SOURCE: Settings `_importData` at `lib/screens/settings_screen.dart:463–580` reaches `BackupService.restore` after file validation and an overwrite dialog without `ParentService`/PIN verification. The equivalent destructive `_confirmReset` path at `:627–658` explicitly asks for the PIN when configured before calling `ProgressService.resetProgress`. `ProgressService.restoreBackupData` at `lib/services/progress_service.dart:709–836` replaces current-child progression and identity/preferences covered by the backup.

**Affected location:** Settings import, backup restore and current active profile. **Existing mitigation:** 5 MiB cap, strict allowlist/value validation, explicit confirmation, credential/control exclusions and best-effort rollback. **Risk:** A local child/user able to use Settings can replace progress through a valid backup despite the configured reset PIN. This is not arbitrary JSON execution, credential import or access to another Firebase UID. **Why it matters:** A confirmation dialog establishes intent, not guardian authority; the existing reset policy can be bypassed through an equivalent replacement path.

**Recommended fix:** Confirm the intended guardian scope; if protected, require fresh parent authorization before destructive apply, capture/recheck the owning profile/workspace across async picker/dialog operations, and keep validation/rollback. Export privacy is separately addressed by SEC-012, not assumed forbidden by the existing policy. **Verification needed:** PIN-enabled import deny/cancel/success, stale profile/account/route, valid and invalid backups, unchanged controls/other profiles. **Remediation priority:** Pre-production authorization-policy parity.

## SEC-004 — Unreadable secure store looks unconfigured

**Current status:** mitigated in source with focused automated regression evidence; physical Android acceptance pending. Original finding/evidence follows for history; see Phase 1 addendum above.

**Finding ID:** SEC-004. **Classification:** POTENTIAL RISK — REQUIRES VERIFICATION. **Severity:** MEDIUM. **Confidence:** High for the conditional source path; medium for real-device reachability/impact.

**Evidence:** SOURCE: `ParentService._loadSecrets`, `lib/services/parent_service.dart:315–341`, catches a secure read failure and clears in-memory PIN/recovery strings. `ParentGateScreen.build`, `lib/screens/parent_gate_screen.dart:36–44`, sends a lock-enabled but `!isPinSet` state to new-PIN setup.

**Affected location:** Secure-store initialization, enabled-lock gate, recovery after plugin/key-store/restore failure. **Existing mitigation:** Secure platform store; no fallback plaintext write; legacy PIN retained until successful secure migration. **Risk:** An inaccessible existing credential may be treated as first-time setup rather than a locked/error state, potentially permitting replacement. An attacker-induced Android failure or a real credential overwrite was not demonstrated. **Why it matters:** Unavailable security state and absent security state have different authorization meaning.

**Recommended fix:** Explicit unconfigured/available/unavailable states, fail-closed retry/recovery UI for an enabled lock, and a deliberate retention policy coordinated with SEC-005. **Verification needed:** Inject read failures in existing test seams, then authorized device tests for restore/key-store failure without deleting real credentials. **Remediation priority:** Pre-production recovery design; no automatic key reset.

## SEC-008 — Firestore owner access lacks server schema restrictions

**Finding ID:** SEC-008. **Classification:** SECURITY WEAKNESS. **Severity:** LOW. **Confidence:** High for committed rule content; deployment unknown (SEC-009).

**Evidence:** CONFIG: `firestore.rules:3–8` grants recursive read/write under `users/{uid}` when `request.auth.uid == uid`, with no field/type/size/collection allowlist or monotonic revision constraint. SOURCE: `lib/services/cloud_progress_repository.dart`, `_ids`, `fetch`, `save`, and `lib/models/cloud_account_snapshot.dart`, `validate`, implement those checks in the normal client.

**Affected location:** The authenticated owner's Firestore subtree. **Existing mitigation:** Strong cross-UID ownership predicate/default deny elsewhere, client schema/450 KiB child bounds, transaction revision checks, malformed-read rejection preserving local state. **Risk:** A custom client or compromised owner session can write unexpected own-UID documents/invalid snapshots, bypassing client-only invariants and causing own-account sync failure or storage/cost growth. No cross-user read/write flaw or server-authoritative educational-score requirement was established. **Why it matters:** Client validation cannot constrain an alternative authorized client.

**Recommended fix:** Narrow intended paths and enforce applicable schema/size/count/revision invariants in reviewed rules without breaking existing snapshots/transactions. **Verification needed:** Emulator rules tests for unauthenticated, A/B, descendants, malformed/oversized fields and valid conflict transactions; separately verify deployed rules. **Remediation priority:** Pre-production cloud hardening, proportionate to owner-scoped impact.

## SEC-009 — Deployed cloud security is not verified

**Finding ID:** SEC-009. **Classification:** POTENTIAL RISK — REQUIRES VERIFICATION. **Severity:** MEDIUM, conditional; not a finding that the live database is open. **Confidence:** High for the visibility/test gap, unknown for external configuration.

**Evidence:** SOURCE/CONFIG: `firebase.json` references `firestore.rules`; production uses `FirebaseAuthBackend` and `FirestoreCloudProgressRepository`. No Firestore emulator/rules harness, app-level App Check initialization, or checked-in deployment pipeline was located. The source SDK/Auth guards do not reveal current Firebase console rules, provider restrictions, authorized domains, email-enumeration policy, App Check enforcement, quotas or alerting.

**Affected location:** External Firebase/Auth deployment and abuse boundary. **Existing mitigation:** Committed owner-only rules, Firebase SDK authentication, local validation/session isolation and friendly retry behavior. **Risk:** A deployment/configuration divergence could invalidate security assumptions or permit abuse. No live endpoint/records were queried and no permissive deployed rule was observed. **Why it matters:** Passing mocked repository tests cannot establish provider enforcement.

**Recommended fix:** Owner-led configuration review, emulator tests, reviewed/authorized rules deployment and provider-specific abuse/usage controls where applicable. App Check is defense in depth, not a replacement for auth/rules. **Verification needed:** Console/deployment provenance plus consenting synthetic A/B account tests only in an authorized environment. **Remediation priority:** Required external verification before claiming production cloud security.

## SEC-011 — Foreground Quiet Hours boundary is stale

**Finding ID:** SEC-011. **Classification:** SECURITY WEAKNESS. **Severity:** LOW. **Confidence:** High, SOURCE; actual clock/lifecycle behavior still needs runtime acceptance.

**Evidence:** `ParentService.refreshQuietHours` and lifecycle/config callers at `lib/services/parent_service.dart:118–126,256–300`; `lib/main.dart:98–113` displays `QuietHoursBlocker` from cached `quietHoursActive`. No foreground timer/boundary callback refreshes it as time passes.

**Affected location:** The implemented device-wide Quiet Hours overlay. **Existing mitigation:** Overnight range handling, inclusive start/exclusive end, refresh on configuration/startup/resume, non-dismissible overlay while active. **Risk:** An app kept in the foreground across a start/end boundary can retain the earlier blocked/unblocked state until another refresh. This is a bounded guardian-control reliability issue, not a remote attack or proof of hard daily/weekly limit enforcement. **Why it matters:** A scheduled restriction must track time while the app remains active.

**Recommended fix:** Recompute at the next boundary and on relevant lifecycle/timezone/clock changes, with cleanup and predictable recovery. **Verification needed:** Foreground start/end, overnight, disabled/equal ranges, clock changes, resume, and disposal tests. **Remediation priority:** Medium-term or before advertising reliable schedule enforcement.

## STRIDE scenarios and verification boundaries

Likelihood below is a **qualitative source-based assessment conditional on the stated prerequisites**, not measured incident frequency or a successful exploit test. “Plausible” means an ordinary reachable local sequence; “conditional” means additional access or failures are necessary; “unknown” preserves missing runtime/external evidence. Each SEC link leads to its canonical evidence, complete impact/mitigation and verification record above or in the linked companion file.

| STRIDE / scenario and evidence | Preconditions and entry point | Boundary → asset / potential impact | Likelihood; severity | Existing mitigation → gap and recommendation |
| --- | --- | --- | --- | --- |
| Elevation / stale parent session, [SEC-001](#sec-001--expired-dashboard-session-is-not-enforced) | Guardian previously unlocked dashboard; app backgrounds/resumes; another local user accesses mounted dashboard. | Expired guardian session → parent settings can still be changed. | Plausible under the stated local handoff; MEDIUM. | PIN entry and lifecycle flag clearing exist → enforce live authority on content/actions and test resume. |
| Spoofing / repeated PIN guesses, [SEC-002](#sec-002--no-pin-attempt-throttling) | Sustained unlocked-device access; `PinUnlockScreen` verification input. | Local child → guardian controls; eventual guessed PIN can grant access. | Conditional on sustained guessing/PIN choice; MEDIUM. | Masked four-digit input and secure storage → central retry/backoff policy; recovery cooldown is separate. |
| Tampering / destructive import, [SEC-003](#sec-003--restore-lacks-parent-auth-parity) | Local Settings access, valid selected backup and overwrite confirmation. | External file / ordinary user → protected current-child progress can be replaced despite reset PIN. | Plausible with a supplied valid file; MEDIUM. | Size/schema/whitelist, consent and rollback → confirm guardian policy and enforce the same authority before apply. |
| Elevation / unavailable store mistaken for setup, [SEC-004](#sec-004--unreadable-secure-store-looks-unconfigured) | Existing lock, secure-read exception, no usable legacy PIN; parent entry. | Unavailable credential state → new-PIN setup could replace intended gate. | UNKNOWN on real devices; MEDIUM conditional. | Secure storage and careful legacy migration → distinguish unavailable from unconfigured; fault/device tests. |
| Availability / OS restore, [SEC-005](secrets.md#sec-005--android-backup-and-secure-storage-recovery) | OS backup/transfer restores data without usable key material; app initialization. | OS restore → parent credential/profile/photo recovery may be incomplete or inconsistent. | UNKNOWN across devices/transfer modes; MEDIUM. | Platform store and explicit export exclusions → intentional backup policy and synthetic retention/recovery acceptance. |
| Deployment authenticity, [SEC-006](secrets.md#sec-006--release-signing-identity) | Review identity is used for intended production distribution, or changed without an update plan. | Build/signing → installed package trust and update continuity. | Signing condition confirmed; harmful distribution/update outcome conditional; MEDIUM. | Valid APK signature/stable package → owner-controlled production identity and data-safe transition plan. Not a demonstrated remote exploit. |
| Availability / OAuth alignment, [SEC-007](secrets.md#sec-007--oauth-signing-alignment) | Artifact signer lacks the provider registration required by its Google sign-in attempt. | APK identity → external account service; login may fail. | UNKNOWN because console registrations are unavailable; MEDIUM. | SDK errors, guest/local operation → verify intended signer/provider alignment and synthetic login. |
| Tampering / own-cloud schema bypass, [SEC-008](#sec-008--firestore-owner-access-lacks-server-schema-restrictions) | Authenticated/compromised owner session uses a custom client under committed rule assumptions. | Client validation → owner's Firestore subtree; malformed own snapshots/storage growth. | Conditional on an authorized alternate client and deployed rules; LOW. | Strong cross-UID rule and read validators → server path/schema constraints and emulator tests. |
| External enforcement divergence, [SEC-009](#sec-009--deployed-cloud-security-is-not-verified) | Actual deployment/provider policy differs from assumed restrictions; provider SDK entry. | App trust assumptions → cloud/account enforcement; impact depends on missing policy. | UNKNOWN; MEDIUM conditional. | Committed owner-only rules and session guards → owner verifies deployed rules, restrictions and abuse controls. No open database observed. |
| Information disclosure / diagnostics, [SEC-010](secrets.md#sec-010--gallery-metadata-logging) | Gallery selection plus access to diagnostics/exported logs. | App metadata → diagnostic reader; personal filenames/local paths may be exposed. | Conditional on log access/collection; LOW. | No photo bytes/tokens or discovered remote collector → redact paths and check synthetic release logs. |
| Restriction reliability / clock boundary, [SEC-011](#sec-011--foreground-quiet-hours-boundary-is-stale) | App stays foreground while Quiet Hours starts/ends; no other refresh. | Time schedule → cached guardian blocker; restriction can start/end late. | Plausible across an ordinary foreground boundary; LOW. | Startup/resume/config refresh → scheduled boundary recomputation and lifecycle/time tests. |
| Information disclosure / portable export, [SEC-012](secrets.md#sec-012--portable-backup-privacy) | User chooses export, then unintended recipient/insecure external storage. | Private child activity → selected external handler/storage. | Conditional on recipient/storage behavior; LOW recommendation. | Explicit action and credential/photo exclusions → privacy/scope messaging; reviewed protected format only if justified. |

Repudiation/monitoring is **UNKNOWN** at external services; no inspected server audit configuration proves either a vulnerability or an implemented control. SEC-013 is a regression-testing recommendation, not an additional attacker scenario. Recommendations above do not authorize implementation or production testing.

Neither lack of child RBAC, deliberately editable user-owned educational scores, missing backup MAC, dormant asset-audio support, large illustrations, nor a missing native Gradle task is by itself a confirmed security vulnerability. They are design facts, recommendations or QA/release issues with separate evidence. Privacy/regulatory conformance, full Web headers/TLS/CORS, provider internal protections, Android/iOS key-store behavior, root resistance and device accessibility/performance were not certified.

## Phase 1 final validation results

Analyzer: 0 issues. Full suite: **1528 passed, 333 existing visual skips, 0 failures**. Focused security suite: **42 passed**, included in the full total; separate unchanged-HEAD SEC-004 reproduction: **1 passed**. Web and Android APK release builds passed; git diff --check passed. Physical Android remains **pending** (no attached device). Exact logs/source hashes are in `.codex-review/parent_security/package/VALIDATION_SUMMARY.json`. No commit, push, deployment, installation, user-data clear or signing/Firebase-rule change occurred.
