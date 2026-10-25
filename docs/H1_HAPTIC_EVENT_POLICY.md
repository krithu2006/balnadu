# H1 haptic event policy

This policy affects optional haptic requests only. It never filters, delays, replaces or throttles an original UI callback, navigation, story selection, search filter, spring animation, scrolling or dragging. H1 implements the policy/service and device preference; no button integrates it yet.

## Vocabulary and conservative mapping

| Semantic event | Default physical mapping | Default spacing eligibility | Intended later use |
| --- | --- | --- | --- |
| `selection` | `HapticSignal.selection` → Flutter `selectionClick()` | Global 120ms minimum | A discrete accepted value/state change |
| `light` | `HapticSignal.light` → Flutter `lightImpact()` | Global 120ms minimum | One valid ordinary activation |
| `confirmation` | **null / silent** | If explicitly mapped later: global 120ms plus status-to-status 500ms | Confirmed completed result, separately approved |
| `warning` | **null / silent** | If explicitly mapped later: global 120ms plus status-to-status 500ms | Meaningful warning, separately approved |

Mappings are constructor-injected and nullable; both status labels can only map to the same two gentle H1 signals. No medium/heavy impact, generic vibrate, waveform, repeated pulse or specialized status API is present in the driver. Physical interpretations vary between devices. No default warning/error buzz is introduced for children.

## Eligibility gates

The request is silent unless all are true: service open; lifecycle foreground; device preference On; native Android/non-Web eligibility; accepted action; enabled control; real value change where applicable; gesture not cancelled; and provided scope still valid for this service/generation. A supplied scope from another service, explicitly invalidated scope, scope created before Off/background, or post-close request fails.

`accepted`, `actionEnabled`, `valueChanged` and `cancelled` are explicit caller inputs. They help test the policy; they do not replace future caller ownership of gesture arbitration. H1 has no global tap listener. A later integration must call only after the native callback accepts the action, compare old/new values, and supply scope cancellation for delayed results. No pulse belongs to pointer-down, long-hold highlighting, spring frames, build, drag/scroll updates, typing, query results or automatic state synchronization.

## Exact bounds, ordering and drops

- Global dispatch minimum: **120ms**, shared by all mapped event types.
- Status dispatch minimum: **500ms between status events**, also subject to global spacing. A status followed by ordinary feedback still uses the global 120ms rule, not an extra universal 500ms freeze.
- Duplicate cache: **128 tokens maximum**, insertion-ordered, each expiring after **2 seconds**. Expired tokens are removed on a request; the oldest entry is evicted at capacity.
- Duplicate scope: token equality is shared across event types. Re-delivering an activation as another semantic label with the same token is suppressed within the cache window.
- In-flight bound: **one pending driver Future/listener**. All later optional requests drop while it remains pending.
- Invalid eligibility or null mapping consumes no token. A valid mapped request consumes its token **before** in-flight/rate checks, so a dropped request is not replayed later merely because its callback repeats.
- Successful or failed dispatched calls consume their spacing budget. Sync/async failure releases the in-flight guard but causes no retry or stronger fallback.

Use fresh opaque tokens per accepted action; repeated delivery of that action shares its token. This is deliberately bounded duplicate suppression, **not eternal exactly-once delivery**. Tokens can be reused after expiry/eviction or service replacement; future callers must not retain and replay old accepted actions. Off/background retains recent token/dispatch history and invalidates old scopes, preventing immediate limit bypass and scoped delayed completions after On/resume. Only close clears history. Unscoped requests cannot automatically prove route ownership; use scopes for all delayed results.

The monotonic default clock is `Stopwatch.elapsed`. Backwards injected-clock movement is clamped. Accepted requests at exactly the spacing boundary are eligible; no timer waits until that boundary. Unsupported/off/unmapped requests do not call the driver or schedule future work.

## Navigation, disposal and backgrounding

`request` returns `void` and is fire-and-forget. Navigation can proceed in the same native handler without awaiting anything. A future owner captures `createScope()` before async work, invalidates it on dispose/route exit/cancellation and passes it when the result is truly accepted. Scope validity alone does not establish successful work.

Inactive, hidden, paused and detached are ineligible; only resumed (or initial lifecycle null before host state delivery) is treated as foreground. Going Off/background or closing invalidates prior scopes; On/resume never sends feedback. Recent token and dispatch history survives Off/background transitions, preserving rate limits when returning. There is no background queue or delayed buzz scheduler.

An already-dispatched platform pulse cannot be recalled. A driver Future that never completes permanently suppresses optional requests for that service instance rather than spawning timeout retries. The original action never waits or fails because of that driver state. Driver errors are observed and contained, including missing plugin, platform, synchronous and asynchronous failure paths.

## Existing feedback outside this policy

The compact page wheel's intentional `HapticFeedback.selectionClick()` stays byte-identical and independent; no migration or new preference gate. Native keyboard/IME, text selection, tooltip long press, system accessibility, native time picker and Android notification-channel feedback retain their own settings and behavior. The existing opt-in development Motion Lab code remains unchanged and is not globally rerouted.

## Evidence boundary

Deterministic clock/recording-driver tests check eligibility, mappings, duplicate bounds and boundary spacing without physical vibration. Lifecycle/disposal/error/hung-future tests establish control-flow safety. Source auditing checks no new ordinary control requests. Real Android touch feel, system-setting interaction, OEM behavior, actuator presence and physical timing remain device-verification work; the review report states actual hardware availability.
