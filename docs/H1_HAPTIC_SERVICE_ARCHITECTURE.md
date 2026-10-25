# H1 central haptic service architecture

Implemented 25 October 2026 (Asia/Calcutta). `lib/services/balnadu_haptic_service.dart` provides optional foreground feedback infrastructure. It adds no haptic call to ordinary application buttons or story cards. Existing reader-wheel and framework/OS feedback remain independent. H2 is a separate proposal requiring approval.

## Components and registration

| Component | Responsibility |
| --- | --- |
| `BalnaduHapticEvent` | Semantic vocabulary: `selection`, `light`, `confirmation`, `warning` |
| `HapticSignal` | Only physical signals allowed in H1: `selection`, `light` |
| `HapticEventMapping` | Immutable, injectable mapping. Defaults selection→selection, light→light, confirmation/warning→null (silent) |
| `HapticEventPolicy` | Immutable spacing and bounded token-history limits |
| `HapticDriver` | `Future<void> play(HapticSignal)` interface, separate from policy |
| `FlutterAndroidHapticDriver` | Built-in Flutter `HapticFeedback.selectionClick` / `lightImpact`; independently guards Android and non-Web |
| `NoopHapticDriver` | Safe no-op for Web and every unsupported rollout host |
| `BalnaduHapticService` | GetX service; validates current preference/platform/action/lifecycle/scope, deduplicates/rate-limits and fire-and-forgets eligible requests |
| `HapticRequestScope` | Per-operation cancellation handle; invalidate on widget/interaction disposal or route exit |
| Recording/failure drivers in tests | Record intended signals without vibrating hardware; simulate sync/async exceptions and never-completing Futures |

`main.dart` registers the service after `SettingsService` is initialized and passes its reactive device preference. GetX invokes `onInit`; it installs a preference worker and `WidgetsBindingObserver`. There is no new dependency, native Android class/channel, native capability query or permission. `SettingsService` remains the preference owner.

The service constructor permits driver, monotonic clock, target-platform/Web eligibility, policy and mapping injection. Production uses `Stopwatch.elapsed`; deterministic tests supply their own clock. Injected clock time is clamped monotonically to prevent a backwards clock from bypassing limits. Invalid negative spacing, nonpositive token lifetime or nonpositive token capacity is rejected during service construction.

## Request path

`void request(event, token: …, scope: …, accepted: …, actionEnabled: …, valueChanged: …, cancelled: …)` returns immediately. It never returns a haptic Future for UI code to await. The calling action remains fully responsible for accepting the gesture/value change and carrying out navigation; the service never invokes, stores or throttles that action.

1. Reject closed/background service, preference Off, unsupported platform, unaccepted/disabled/no-change/cancelled action and invalid scope.
2. Resolve semantic mapping; a null mapping is silent.
3. Expire bounded token history, reject an existing token and record the valid mapped request.
4. Drop if a driver Future is already pending or spacing has not elapsed. No work is queued or retried.
5. Dispatch one allowed physical signal. Record dispatch times before calling the driver; safely observe completion/errors without blocking the caller.

For future synchronous activation, use a fresh token created for that accepted action and share it between nested/semantic hooks. For future asynchronous results, create the scope **before** starting work and invalidate it in the owning widget's disposal/route-exit path. Pass actual acceptance/value-change/cancellation conditions; the service cannot infer them from pointer events or arbitrary callbacks. H1 contains no such button integrations.

## Platform and installed SDK facts

The installed working SDK is Flutter **3.47.7**, Dart **3.13.5**, framework `abaf9c523780a608bd46686fd5e53740a07077f8`. Its local `packages/flutter/lib/src/services/haptic_feedback.dart` exposes the expected selection/light/medium/heavy/vibrate APIs. It also genuinely exposes `successNotification`, `warningNotification` and `errorNotification`; those names were verified in this installed source rather than invented. **H1 deliberately calls none of the notification, medium, heavy or generic-vibrate methods.** Semantic status labels do not imply specialized status hardware output.

Installed engine `PlatformPlugin.java`, `vibrateHapticFeedback`, maps selection to Android `CLOCK_TICK` and light impact to `VIRTUAL_KEY`, using `View.performHapticFeedback` without flags that override the system setting. Notification variants in that SDK are API-30-gated, another reason not to depend on them for this rollout. H1 adds no force/ignore-setting flag, custom waveform, amplitude, repeat, fallback vibration or native channel.

| Host | H1 behavior |
| --- | --- |
| Native Android | Eligible only while opt-in preference is On and action/policy/lifecycle checks pass |
| Flutter Web, including Android browsers | No-op regardless of browser-reported target platform; no `navigator.vibrate`, polyfill or driver platform call |
| Windows/Linux/macOS | No-op for this rollout |
| iOS/Fuchsia/other non-Android targets | No-op for this rollout |
| Android with missing actuator, unsupported effect or system feedback disabled | Silent outcome is acceptable; driver result does not assert hardware presence or physical success |

`isSupported` means rollout **platform eligibility**, not hardware capability detection. Flutter's API exposes no hardware-success result or system-haptic preference getter here. The source confirms the standard view-based path, but actual OEM/system-settings behavior and feel require physical Android verification. The existing notifications dependency may already declare vibration permission; the verified claim is **no new permission**, not that the application has none.

## Failure, lifetime and latency behavior

Synchronous driver throws, `MissingPluginException`, `PlatformException` and asynchronously rejected Futures are contained. Completion/error releases the single in-flight guard. A failed dispatch still consumes its token and spacing budget; there is no fallback pulse or retry that could arrive after navigation.

Only one driver Future/listener is pending at a time. If it never completes, future optional requests from that service instance drop indefinitely while every original UI action stays responsive. H1 intentionally does not time out and redispatch, which could accumulate channel work or create late buzzes. This is a conservative failure mode, not a claim that Android can cancel a call already handed to the platform. Reinitializing the service creates a new instance; H1 never automatically restarts it to retry feedback.

Off and background/inactive/hidden/paused/detached states invalidate existing scopes while retaining recent tokens and dispatch times, so Off→On or background→resume cannot bypass duplicate/spacing limits. Only `resumed` is foreground. Nothing is replayed on resume or On. `onClose` additionally clears bounded history, disposes the reactive worker/lifecycle observer and rejects subsequent requests. A pending platform completion only releases its guard and never initiates a second request.

No app-wide input lock, navigation delay, `AnimationController` listener, timer queue, build callback or scroll listener is introduced. Existing `SpringPressFeedback` remains byte-identical, with press scale .97 / stiffness 900 / damping ratio 1 and release stiffness 500 / ratio .78.

## Review and limitations

`HAPTIC_EVENT_POLICY.md` gives exact drop/token semantics; `SETTINGS_PREFERENCE_SPEC.md` gives storage/cloud exclusions; `PROTECTED_FEATURES_AUDIT.md` records source hashes and scoped comparisons. Source copies/diffs and real screenshots are included in the portable review ZIP. Actual focused/full test counts and build/analyzer outcomes are recorded by the implementation report and machine-readable validation summary.

Tests can prove requested semantic/physical mappings, no-op guards and error containment; they cannot establish physical strength, audible actuator noise, OEM timing, TalkBack quality or Android performance. A Web release build proves compilation, never vibration. H1 ends before any ordinary control sends a production request.
