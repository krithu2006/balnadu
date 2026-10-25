# H2 integration proposal — requires separate approval

H1 stops after the central service, device-local preference, Settings control, tests and review evidence. **None of the ordinary targets below calls the service in H1.** The existing reader page-wheel call remains separate and protected. This proposal defines a reviewable future scope; it does not authorize H2 implementation.

## Proposed ordinary activation scope

Use one `light` request only after an enabled native callback has accepted an action. Keep original navigation/action immediate; never await platform completion, add a timer, or tie requests to pointer-down, spring frames, long-hold highlighting, build, scroll or drag.

| Screen | Exact future candidates | Accepted event and exclusions |
| --- | --- | --- |
| Story Detail | Read Story, Read Comic `_LiquidActionButton` callbacks | One accepted reader route; preserve Step 1 spring, destinations and activation semantics |
| Home | Existing spotlight, Explore and continue-reading story/comic card callbacks in `home_story_cards.dart` / `home_screen.dart` | One accepted story/resume action; no signal for a cancelled horizontal/vertical gesture; Home navigation and rail excluded |
| All Stories | Existing page-local `StoryListCard` activation | One accepted story selection; avoid globally instrumenting the shared card and do not signal during scrolling |
| Search | Main discovery/result card, nested Read Comic, View All, nonempty clear-search | Distinct native callback owns each event; parent and comic child must not double-signal; empty clear does nothing |
| Settings | Color-theme picker entry, reading-style entry, allowed language menu entry, theme Done, About entry | Only actual opening/closing/route actions; do not add generic light feedback to selection callbacks listed below |
| About | Three contributor links; FAQ entry; Contact Support; Report an Issue; Share Balnadu; Licenses | Accepted existing handler only. Native external mail/browser/share feedback remains separate; URL/share failure is not success |

These families are the exact proposed **ordinary H2 review candidates**. Native back controls, OS dialogs, Profile, navigation clusters, reader chrome, auth, parent gates, quizzes and data mutations are outside this proposed ordinary rollout. A later review may narrow the list after Android testing. No global wrapper or change to `SpringPressFeedback` is proposed.

## Selection/state changes

A semantic `selection` request replaces a generic impact; it is not an additional second pulse. Compare previous and accepted new value at the existing state owner. Rejected, disabled, already-selected and cancelled operations stay silent.

| Screen | Candidate | Exact trigger |
| --- | --- | --- |
| Search | Virtue, character and festival/discovery filter chips | A real accepted filter toggle; no typing, debounce, result rebuild or horizontal scroll ticks |
| Settings | Palette card, appearance, reader text size, line spacing and voice gender | A different value committed by the native callback; scope shared palette controls to the approved Settings caller |
| Settings | Language option and Reading Style option | Different locale/style accepted after parent lock checks; no shared-reader instrumentation |
| Theme picker | Local Light/Dark preview selector | Optional separate preview-state change; never also count it as global theme persistence |
| About FAQ | Existing twelve FAQ headers | One real expanded/collapsed state change; do not signal while the answer crossfade/arrow animates or during sheet scrolling |

Native switches/sliders, App Touch Feedback itself, reminder controls and OS time pickers should remain uninstrumented in H2. Continuous narration rate/pitch dragging is not a discrete selection event. H1 preference On/Off stays silent; introducing a test pulse would require another explicit product decision.

## Success/warning events belong to a later semantic review

The service exposes `confirmation` and `warning`, but their production mappings are Off by default. They do not claim a specialized success/warning Android waveform. Do not activate them merely because an asynchronous operation was started.

| Future event family | Possible semantic event | Required review before any integration |
| --- | --- | --- |
| Export/share | Confirmation after verified completion only | Distinguish user cancel, provider handoff and actual completion; avoid duplicate activation/status signals |
| Import/restore/reset | Confirmation or warning after existing parent approval and successful completion | Destructive/state-sensitive flow, rollback, current-screen ownership and stale completions; schema/data behavior stays unchanged |
| Authentication/cloud | Later semantic review only | Never imply authentication/sync success before backend confirmation; cancel stale or off-screen results |
| Quiz/progress rewards | Later semantic review only | Preserve learning behavior; avoid punishment-like heavy/error vibration and repeated celebration |

No status cue should arrive after the owning widget is disposed or after navigation replaces that interaction. Future async hooks need a fresh cancellation handle, invalidate it on dispose/route exit, and recheck the actual accepted result. H1's no-queue policy does not make a stale future callback valid automatically.

## Always-protected exclusions

Entire Profile; Home floating navigation, desktop rail, drag/selection/animations; Page Curl; Layered Manuscript Vertical Flow; compact glowing page wheel and its existing direct `selectionClick`; comic magnifier, popup and zoom; reader navigation/narration; artwork/content/translations; account/cloud and backup schemas; notification channels and native/system/keyboard/time-picker feedback. H2 must not migrate, retune, gate or globally intercept any of these.

## Readiness and release gate

Ready in H1: Android-only driver selection, explicit device-local opt-in, mockable policy/driver/clock, duplicate/rate controls, lifecycle/disposal/cancellation guards and safe no-op/failure handling. H2 should use a fresh opaque token per accepted action and one owner per event; suppressed haptics must never suppress UI callbacks.

Before approved rollout, connect physical Android devices and verify On/Off and Android system touch-feedback settings; ordinary light/selection feel; repeated taps and scroll cancellation; no delayed pulse on navigation/background/resume; OEM/no-actuator silence; accessibility/TalkBack; and coexistence with native feedback. Include an older supported API device and a current device where practical. Keep Web and desktop silent. Host unit/widget tests and release Web compilation are not physical-hardware evidence.

No H2 buttons are connected in this task. Stop after H1 and review the package first.
