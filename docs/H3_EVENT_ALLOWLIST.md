# H3 event allowlist — authorized Stage C

Audited from the preserved task-entry working tree and authorized for Stage C
after Stage A and Stage B passed their focused and visual checks. Only the four
event types below are in scope. No event is inferred from an ordinary button press.

| Event type | Existing owner | Verified boundary | Semantic event |
| --- | --- | --- | --- |
| Quiz final result accepted | `QuizController.selectAnswer`, `lib/screens/quiz_screen.dart:39–60`; `_InteractiveQuizScreenState.next`, `lib/screens/interactive_quiz_screen.dart:48–63` | Final question completed; original `ProgressService.recordQuizResult` returned normally; final result state accepted | `confirmation` |
| Explicit Settings restore completed | `_importData`, `lib/screens/settings_screen.dart:448–509` | User accepted existing Restore dialog; validated backup's existing `BackupService.restore` Future completed normally; progress dialog dismissed; existing success-message branch reached | `confirmation` |
| Backup validation rejected | `_importData`, existing size/empty/decode/FormatException branches at lines 458–474 and 510–513 | Existing user-visible `settings_backup_invalid` message, using unchanged rules | `warning` |
| Import/restore failed | `_importData`, existing catch at lines 514–515 | Operation threw and existing user-visible `settings_import_failed` branch is reached | `warning` |

Line numbers above are from the preserved task-entry source. Final review will
include current file locations and the task-only patch.

## Exact scope and event meaning

Quiz confirmation means **final result accepted**, not guaranteed durable saving.
`ProgressService.recordQuizResult` is synchronous (`progress_service.dart:871–923`)
and starts unawaited preference writes at lines 909–914. H3 must not change this
API, scoring, badge evaluation, progress writes or cloud behavior. A throw from
the original result callback produces no confirmation.

Settings confirmation follows only its explicit local restore workflow. Do not
add haptics inside `BackupService.restore`: cloud/data management callers also
use that service. Keep backup validation, schema, transaction, rollback and
notification synchronization unchanged.

## Existing central mapping and policy

Introduce named `HapticEventMapping.confirmedActions` in the existing central
service: `selection → selection`, `light → light`, `confirmation → selection`,
`warning → light`. Activate that mapping at the existing service registration in
`main.dart`. Preserve the default constructor's silent status mapping, including
the original H1 default-silent test. No stronger signal or vibration pattern is
introduced.

All requests continue through `BalnaduHapticService`: Android-only physical
driver; Web/desktop no-op; device-local opt-in default OFF; 120 ms global
spacing; 500 ms status spacing; two-second token history; at most one pending
driver Future; foreground-only, fire-and-forget, safe error handling. Shared
preference storage/export/cloud code remains untouched.

## One-shot owner and deferred-work rules

New `VerifiedHapticOperation` is a small request-ownership helper, not a haptic
service or queue. It captures the optional existing registered service, its
scope and one opaque stable token before an operation's asynchronous work or
legacy quiz delay. It accepts only `confirmation` or `warning`, consumes its
terminal outcome before inspecting eligibility, catches optional service/owner
probe errors and invalidates the scope on completion/disposal. A repeated
callback stays consumed even after the central two-second token lifetime.

Every emission requires the captured owner to be mounted and its captured
`ModalRoute` to be current. Service scope validity additionally prevents a pulse
after backgrounding or OFF/ON. Never recapture the service or renew an invalid
scope when a delayed callback happens. Never retry a rate-limited request.

Legacy quiz ownership is bound by the actual native `_QuestionView` answer
callback immediately before calling the unchanged `selectAnswer` API. Capture
the completion one-shot only for the accepted final answer, before the existing
1,100 ms delay. Keep a local reference in that delay so retry/new-run ownership
cannot be substituted. Invalidate in `restart` and `onClose`. Binding does not
emit feedback and no build method emits feedback.

Interactive quiz captures its run's completion one-shot immediately before the
existing final `next` commit. Emit after the original result callback returns;
existing `saved` plus the one-shot prevents repeats. Dispose invalidates; retry
invalidates and resets only tactile ownership.

Settings captures the import attempt before picking. One stable opaque token
belongs to the whole import flow; cancellation stays silent and `finally`
invalidates every phase. Emit only beside existing message branches, after the
progress dialog is dismissed. The existing control flow plus a local terminal
guard permits only one warning or confirmation per flow.

**Native-picker lifecycle caveat:** Android's OS picker can background the app,
which intentionally invalidates an earlier request scope. Only two explicit user
acceptance boundaries may replace the current phase: accepting a non-null picked
file creates its validation one-shot before length/read Futures; accepting the
existing Restore button creates its restore one-shot before restore. Invalidate
the previous phase when moving to the next and reuse the import flow's token.
Never renew after arbitrary Future completion or background/resume. Duplicate
Restore callbacks reuse the already captured restore one-shot. No phase change
emits a pulse: validation must reject or restore must actually complete first.

## Explicit exclusions

- Export/share success: share-sheet completion does not prove saved/transferred
  data. No success pulse for file preparation or share initiation.
- Clear-cache completion: awaitable but unnecessary for this narrow first H3
  allowlist; no new event.
- Routine quiz answers, wrong answers, hint/review/retry taps, page changes,
  scrolling, disabled controls and per-character validation.
- Generic Snackbar hooks, passive logs, recurring retries, automatic badges,
  avatar evolution or background progression.
- Profile controls/workflow, auth, cloud sync, parent PIN/security, reset flows,
  notifications and all reader/magnifier interactions.
- Direct page-wheel `HapticFeedback.selectionClick` remains independent and
  byte-identical; do not route it through App Touch Feedback.

Existing Settings Import has no H2 light request on its native `_ActionButton`,
so H3 adds no duplicate tap pulse. Existing H2A/H2B call sites remain unchanged.

## Focused acceptance coverage

Use the injectable existing driver and real event owners. Record semantic
requests and driver dispatches separately; never label these hardware proof.
Test accepted quiz and completed restore, thrown result/restore, existing backup
validation warning, cancelled picker/dialog, OFF, Web, desktop, Android mapping,
duplicate delivery beyond two seconds, disposal/current-route rejection,
background/resume, OFF/ON scope invalidation, 120/500 ms cooldown and no retries.
Run existing H1/H2A/H2B and backup/cloud preference-exclusion regressions. Native
FilePicker is testable through exported `FilePickerPlatform.instance` and real
`PlatformFile` objects. Drive the existing Settings Import button and Restore
dialog rather than testing a synthetic success callback.
