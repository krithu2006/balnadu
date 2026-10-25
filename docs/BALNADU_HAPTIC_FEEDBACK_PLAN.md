# Balnadu haptic feedback plan

Status: **proposal only**, audited 24 October 2026 (Asia/Calcutta). No production haptic implementation, dependency, Android channel, preference key, backup schema, cloud field, or stored user data is changed by this plan. Step 3 adds visual press feedback separately; its spring is not a vibration trigger.

The objective is a brief, intentional response to a completed user action, suitable for children aged 6–12. Device feel cannot be established by screenshots, widget tests, an emulator, or a Web build. No identical vibration strength across Android manufacturers is promised.

## 1. Existing behavior: source-backed inventory

The audit searched `lib/`, platform projects (`android/`, `web/`, `ios/`, `macos/`, `linux/`, `windows/`), `pubspec.yaml`, dependency resolution, and relevant installed Flutter/dependency source. It checked `HapticFeedback`, `Feedback`, `enableFeedback`, vibration/haptic names, platform channels, long-press handlers, tooltips, text selection, time pickers, switches, and drag controls. File/line references describe the audit snapshot; named widgets/methods remain the stable reference if subsequent visual wrappers move lines.

**There is one explicit production `HapticFeedback` call site and one opt-in development Lab call site. This does not mean those are the only ways the app can vibrate.** Flutter defaults and notification channels also matter.

| Area/control | Existing haptic or feedback | Code evidence | Audit conclusion |
| --- | --- | --- | --- |
| Compact reader page wheel, used by Story and Comic readers | `unawaited(HapticFeedback.selectionClick())` when an intentional interaction changes the highlighted index; guarded by `!kIsWeb` and Android target | `lib/widgets/reader_page_wheel.dart:459–470`, `onPageChanged`; `_intentional` is set for a user drag/tap, not automatic synchronization | **Explicit, active, protected. Preserve exactly.** It is per highlighted page change, not per animation frame. |
| Motion Lab `SpringGlassButton` | Optional selection click on the native InkWell `onTap`, before its action; `haptics` defaults false | `lib/dev/motion_lab/lab_widgets.dart:70–83`, `:132–137` | **Explicit opt-in implementation.** Current call sites in `motion_lab.dart` omit the option, so the shipped Lab buttons default to no explicit haptic. Do not enable it in Step 3. |
| Production `SpringPressFeedback` | No haptic API call, no added vibration, no replacement of native feedback | `lib/widgets/spring_press_feedback.dart`, `pressedScale` / `pressSpring` / `releaseSpring`, `Listener` and native state-controller bridge | Visual-only reusable component. Do not add haptics to its pointer-down handler or animation listener. |
| Story Detail Read Story / Read Comic | Existing InkWell tap feedback, no explicit haptic | `lib/screens/story_detail_screen.dart:480`, `_LiquidActionButton`; `:503` InkWell | Android Material tap feedback is normally a click sound, not a vibration. Step 1 stays intact. |
| Home spotlight / Explore / continuation cards | Existing InkWell tap feedback, no explicit haptic | `lib/widgets/home_story_cards.dart:21`, `_BannerSurface`; `:113` InkWell | No app-authored vibration for normal selection. Step 2 stays intact. |
| Home utility menu | Native IconButton; tooltip may emit long-press feedback | `lib/screens/home_screen.dart:471–489`, `home_utility_menu_button`, tooltip `home_menu` | No explicit app haptic. A touch-and-hold tooltip is a separate native feedback path. |
| Home floating navigation track and Search action | Native InkWell click feedback; no explicit haptic in the nav implementation | `lib/widgets/glass_nav_cluster.dart:523`, `_tap`; icon-only Tooltip at `:601` | **Protected.** Do not add selection ticks, button impacts, or vibration to drag, selection, or tap. Preserve existing tooltip feedback where that variant exists. |
| All Stories tiles | Native `StoryListCard` InkWell tap feedback; no explicit haptic | `lib/widgets/story_list_card.dart:189`; `AllStoriesPage` in `lib/screens/search_tab.dart` | No app-authored vibration. Do not instrument shared cards globally. |
| Search discovery/result story cards and separate Read Comic action | Native InkWell feedback; Read Comic Tooltip can request long-press feedback | `lib/screens/search_tab.dart`, `_DiscoverStoryCard` (audit `:621`, `:672–684`) | No explicit app haptic for tap. Main card opens `StoryReaderScreen`; circular `discover_comic_<id>` action opens `ComicReaderScreen`. Preserve both callbacks and the existing tooltip path. |
| Search category/discovery chips | Native InkWell tap feedback | `lib/screens/search_tab.dart`, `_DiscoverChip` (audit `:843`) | No explicit haptic; a future selection tick should depend on actual filter-state change. |
| Search View All | Native TextButton tap feedback, correct route to `AllStoriesPage` | `lib/screens/search_tab.dart`, `_SectionHeading` (audit `:481`), Search callback | No explicit haptic; preserve the existing navigation. |
| Search clear button | IconButton tap feedback and native close tooltip | `lib/screens/search_tab.dart`, `_SearchField` (audit `:415–418`) | No explicit tap haptic. Tooltip touch-and-hold can already vibrate. |
| Search text field; other editable text fields throughout the app | Native text selection long-press haptic on Android; selection-handle movement can issue selection ticks | Search `_SearchField` (audit `:396`); installed Flutter `widgets/text_selection.dart:1477–1481`, `:2780–2788` | Existing **framework-default haptics**, outside a visual spring. Typing/IME haptics are also governed by the user's keyboard. Do not add per-keystroke haptics or intercept text selection. |
| Settings appearance, text-size, line-spacing, voice choice buttons; menu/expand/action rows | Existing Material tap feedback; no explicit haptic | `lib/screens/settings_screen.dart`, `_SegmentedSettingRow`, `_ChoiceButton`, `_ExpandableRow`, `_ActionButton`, `_ReadingStyleRow`, `_LanguageSettingRow` | No app-authored tap vibration. Value changes and action completions need different future signals. |
| Theme gallery cards and Done | Native InkWell/button tap feedback | `lib/widgets/theme_picker.dart`, `_ThemePreview` (audit `:200`) and `theme_picker_done` (`:147`) | No explicit theme-selection vibration. Native preview SegmentedButton feedback is retained. |
| Settings language and reading-style option sheets | Native ListTile/InkWell feedback, no explicit haptic | `lib/widgets/language_toggle_button.dart:46`, `_LanguageMenuRow` (`:300`); `lib/widgets/reading_style_selector.dart:131`, `_ReadingStyleOption` | Shared with protected readers; future hooks must be caller-scoped, never global. Parent language lock remains authoritative. |
| Settings notification reminder time picker | Framework time-picker vibration on dial selection / hour-minute mode changes | `lib/screens/settings_screen.dart`, `_NotificationSettingsControls._toggleDaily` / `_changeDailyTime` (audit `:637`, `:655`); Flutter `material/time_picker.dart:2921–2939`, `:2964` | **Already has framework-default vibration.** No new pulse inside its dial, text-entry mode, or drag path. |
| Family Dashboard quiet-hours/reminder time pickers | Same native time-picker vibration | `lib/screens/family_dashboard_screen.dart:250`, `:259`, `:287`; SDK time picker above | Existing, unchanged; not part of Step 3 or automatic future instrumentation. |
| Settings switches and narration sliders | No explicit app haptics; these are Material Switch / Slider controls | `lib/screens/settings_screen.dart`, `_SwitchRow`, `_NotificationCell`, `_NarrationSlider` | Preserve native gestures. Do not add a vibration for every drag update. |
| Family Dashboard adaptive switches | Android uses Material control; iOS adaptive Cupertino switch has its own native-style haptic implementation | `lib/screens/family_dashboard_screen.dart:1163`, `:1409`; Flutter `cupertino/switch.dart:661` | Android/Web are the current target platforms. Keep adaptive semantics and platform behavior unchanged; do not infer absence on other platforms. |
| Profile avatar hold and achievement hold | Custom GestureDetector callbacks have **no inherent Material haptic** | `lib/widgets/profile_sections.dart:497–502`; `lib/screens/profile_tab.dart:563–566` | No explicit app haptic; this does not authorize adding one. Entire Profile is protected. |
| Profile header IconButtons, achievement/word actions | Material click feedback; header/other Tooltips can vibrate on touch-and-hold | `lib/screens/profile_tab.dart:298–315`, `:358`; `lib/widgets/profile_sections.dart:1240–1245` | Preserve all existing behavior; excluded from H1–H3 integration. |
| Page Curl / Vertical Flow / artwork zoom and pan | No explicit haptic calls in those implementations | `lib/widgets/page_flip_view.dart`, `lib/widgets/vertical_flow_view.dart`, `lib/widgets/manuscript_page_view.dart`, `lib/widgets/comic_panel_view.dart` | **Protected.** No pulse on page frames, scroll, pinch, pan, or automatic resume. The separate shared page wheel retains its existing ticks. |
| Floating comic magnifier | GestureDetector + pointer Listener; no explicit vibration; its tooltip uses manual trigger mode | `lib/widgets/comic_text_magnifier.dart:1218–1246` | **Protected.** No new vibration on handle press/drag, lens updates, artwork toggle, or zoom; popup remains within the comic. |
| Story narration bubble | GestureDetector plus Tooltip; no explicit narration haptic | `lib/screens/story_reader_screen.dart:1655–1679` | Tooltip touch-and-hold can use native feedback. Preserve narration and reader chrome unchanged. |
| Quiz answers, submit/next/share, parent/account/auth/backup actions, glossary dialogs | Native Material tap feedback; no explicit application haptic | `lib/screens/quiz_screen.dart`, `interactive_quiz_screen.dart`, `parent_gate_screen.dart`, `lib/widgets/auth/`, `glossary_popup.dart` | No blanket claim of silence: tooltips/text selection/OS UI may provide feedback. New semantic success/warning cues require later review. |
| Interactive Quiz ordering drag | Explicit immediate `ReorderableDragStartListener`; no `LongPressDraggable` or explicit haptic call | `lib/screens/interactive_quiz_screen.dart:284–328`; Flutter `widgets/reorderable_list.dart:1408–1458` | Do not incorrectly attribute `LongPressDraggable`'s default haptic to this control. Leave dragging unchanged. |
| Local notifications: daily reading reminders, streak warnings, badge unlocks, new stories | Android channels and notification details omit `enableVibration`; resolved dependency defaults it to **true** | `lib/services/local_notification_service.dart:92–105`, `:246–303`, `:339–375`, `:484–505`; `flutter_local_notifications` **22.3.1** `notification_channel.dart:19` / `notification_details.dart:122` | **Existing potential OS notification vibration**, conditional on permissions, channel/user settings, schedules, and enabled preferences. This is distinct from foreground touch feedback. Preserve it. |
| Native Android integration | MainActivity's custom channel only prepares installed APK sharing; no custom vibrator/haptic implementation | `android/app/src/main/kotlin/com/balnadu/app/MainActivity.kt:8–29`; all Android source searched | No custom Android haptic channel found. The existing notification dependency's manifest already declares `android.permission.VIBRATE`; do not claim the merged app has no vibration permission. |

### Why Material defaults matter

Installed Flutter `material/ink_well.dart:333`, `:755` defaults `enableFeedback` to true. A successful tap invokes `Feedback.forTap` (`:1220–1224`), which requests Android system click sound; a registered long-press handler invokes `Feedback.forLongPress` (`:1245–1249`), which requests a haptic. IconButton also enables feedback by default (`material/icon_button.dart:789`, `:818`; Material 3 defaults at `:1059`). This is not evidence of an automatic vibration for every ordinary tap.

Flutter `material/tooltip.dart:396–397` defaults to long-press trigger with feedback enabled. `widgets/raw_tooltip.dart:714–716` calls `Feedback.forLongPress` when a touch-and-hold creates the tooltip. The app has no explicit `enableFeedback` overrides or global tooltip-feedback override in the audited source. GestureDetector alone does not create these Material feedback calls. Native/system-owned UI, assistive technology, and IMEs can add their own sensations; code auditing cannot establish what a particular phone actually emits.

Older `docs/draggable_navigation_report.md` says there were no `HapticFeedback` calls at the time of that earlier work. It is historical context, not the current inventory: the later reader page wheel has the explicit call documented above.

## 2. Installed SDK API and platform facts

Audited installed Flutter **3.47.7 stable**, framework revision `abaf9c523780a608bd46686fd5e53740a07077f8`, Dart **3.13.5**. Verify this version again before implementing a future phase. These are source-checked APIs, not assumptions from an older Flutter release:

| Flutter API in `services/haptic_feedback.dart` | Exists here? | Android implementation in the installed engine |
| --- | --- | --- |
| `selectionClick()` (`:90`) | Yes | `CLOCK_TICK` |
| `lightImpact()` (`:40`) | Yes | `VIRTUAL_KEY` |
| `mediumImpact()` (`:56`) | Yes | `KEYBOARD_TAP` |
| `heavyImpact()` (`:73`) | Yes | `CONTEXT_CLICK`; avoid for ordinary child-facing actions |
| `vibrate()` (`:23`) | Yes | `LONG_PRESS`; preserve native uses, do not use as ordinary-button fallback |
| `successNotification()` (`:111`) | **Yes** | `CONFIRM` on API 30+, no effect below 30 |
| `warningNotification()` (`:129`) | **Yes** | `KEYBOARD_TAP` on API 30+, no effect below 30 |
| `errorNotification()` (`:145`) | **Yes** | `REJECT` on API 30+, no effect below 30; not recommended for normal quiz mistakes |

The local engine source confirms the mappings and API gates: `engine/src/flutter/shell/platform/android/io/flutter/plugin/platform/PlatformPlugin.java:193–225`. It calls `View.performHapticFeedback` without flags that override system preferences. These methods are semantic requests; Flutter does not expose exact amplitude/duration, a success boolean, hardware presence, or system-haptic preference getters through this API.

The app compiles with Android SDK 36. Its minimum/target values inherit the installed Flutter extension, currently minimum **API 24**, target **API 36** (`android/app/build.gradle.kts:12`, `:26–27`; Flutter `FlutterExtension.kt:26`, `:34`). Therefore API 24–29 is a real compatibility consideration for optional notification signals.

Android's recommended view-based haptics honor touch-feedback settings and need no additional vibration permission. Hardware interpretation varies. Do not set flags that bypass system preferences. A silent outcome is acceptable. [Android: Add haptic feedback to events](https://developer.android.com/develop/ui/views/haptics/haptic-feedback)

Custom `VibrationEffect` use introduces permission and device-capability concerns. Predefined effects begin on Android 10/API 29; primitive compositions are Android 11/API 30+ with support checks. They are unnecessary for this proposed ordinary-button feature. [Android haptics API reference](https://developer.android.com/develop/ui/views/haptics/haptics-apis)

Avoid one-shot/waveform fallbacks for routine taps. Hardware without amplitude control can render a custom effect unexpectedly strongly; unavailable effects should be allowed to stay silent. [Android: Create custom haptic effects](https://developer.android.com/develop/ui/views/haptics/custom-haptic-effects)

**Recommendation: built-in Flutter APIs first; no new plugin or native vibration integration.** A future native adapter might expose `hasVibrator` / capability reporting if a verified product need appears. Its benefits would be honest support messaging and richer semantic mapping; its costs include Android-version gates, OEM testing, exception/fallback handling, ongoing engine compatibility, and additional maintenance. This requires a separate reviewed proposal; no plugin is justified merely to produce a click.

For Flutter Web, explicitly return before calling the driver (`kIsWeb`). Treat all browsers as a safe no-op, including Android browsers. Do not use `navigator.vibrate`, permission prompts, a polyfill, or an assumption based on the browser reporting an Android target. Windows/macOS/Linux are also no-op in the proposed first rollout. Missing plugins, unavailable effects, disabled hardware, and unsupported hosts must never interrupt an action.

## 3. Proposed interaction map

Every entry below is a **future recommendation**, not authorization to change protected surfaces or a statement that it has been implemented.

| UI event/control | Current behavior | Proposed future behavior | Timing / duplicate rule |
| --- | --- | --- | --- |
| Story Detail Read Story / Read Comic | Native tap sound; visual Step 1 spring | One `lightImpact` in H2 after separately approving haptic integration into the preserved Step 1 callback | Confirmed valid activation only; original reader navigation runs immediately |
| Home spotlight / Explore / continuation story or comic | Native tap sound; visual Step 2 spring | One `lightImpact` in H2 after approval | Same accepted selection/resume event; none on initial pointer-down or cancelled swipe |
| Home utility menu | Native tap sound; tooltip may vibrate | Optional one light impact on confirmed open | Preserve tooltip; never instrument the protected Home nav |
| All Stories tile | Native tap sound; visual spring | One `lightImpact` on accepted story selection | Not on scrolling/cancel; no global `StoryListCard` instrumentation |
| Search result/discovery story card | Native tap sound | One `lightImpact` on accepted Story Reader activation | Separate action from the nested Read Comic button, with one handler owning each |
| Search Read Comic action | Native tap sound; tooltip may vibrate | Optional one light impact on confirmed Comic Reader activation | No pulse simply because a tooltip appeared; no parent/child double signal |
| Search View All | Native tap sound | One `lightImpact` when the existing All Stories route is accepted | No delayed navigation, no second pulse when All Stories builds |
| Search category/discovery/filter chip | Native tap sound | `selectionClick` only if controller selection actually changes | Compare before/after state; no event for a rejected/no-op selection |
| Search clear action | Native tap sound; tooltip may vibrate | Optional light impact only when nonempty text is actually cleared | No pulse during typing, debounce, query execution, or result rebuilding |
| Search text field / IME / selection | Existing system/Flutter/keyboard behavior | Preserve; **no new haptic** | No per-key, per-search-result, or selection-handle instrumentation |
| Settings palette card | Native tap sound | `selectionClick` when a different palette is committed | Shared selection event wins over generic card activation; already-selected palette stays silent |
| Settings appearance / text-size / line-spacing / narration voice choice | Native tap sound | One `selectionClick` for an actual committed value change | No pulse on rebuild/reload or old==new; semantic pulse replaces generic button impact |
| Settings language choice | Native tap sound | One selection click for a different accepted locale | Parent lock / cancelled sheet / repeated active language: none; no global shared-reader hook |
| Settings reading style choice | Native tap sound | One selection click for a different accepted style, Settings caller only | Reader sheet and reader mechanics excluded |
| Theme gallery preview Light/Dark | Native SegmentedButton | Optional selection click on actual **local preview** change | Distinct from persisting global appearance; do not double-trigger both |
| Theme gallery Done / Settings menu, advanced-narration expand, About | Native tap sound | Optional light impact on successful activation | One owner; not another pulse on route opening or expand-animation completion |
| Settings audio preview | Native tap sound | Prefer no new haptic while listening; optional light impact only if product testing supports it | Never on audio frames, speech callbacks, timer ticks, or failure to start |
| Native switches and sliders | Existing gestures; platform defaults where applicable | Keep native; no global button wrapper or per-drag pulse | Optional later commit tick requires review and audit of platform defaults |
| Reminder time picker | Existing framework vibration | Preserve dial/default feedback | No additional haptics inside native picker; optional outer confirmation cannot double its completion event |
| Export/import/reset/cache operation | Native tap sound; visual statuses | Optional `successNotification` only after verified completion; optional warning for a real validation failure | Prefer completion signal **instead of** activation impact for the operation; cancelling picker/dialog stays silent |
| Destructive confirmation prompt | Native button feedback | Optional short warning on a meaningful confirmation/validation event | Not on opening every dialog, not repeatedly while validation text rebuilds |
| Quiz selection / answer confirmation / result | Native Material feedback | Candidate for H3 only: one selection tick on actual choice, optional gentle completion signal | Do not punish wrong answers with heavy/repeated vibration; no per-score-count animation pulse |
| Account/auth/parent-zone successful actions | Native controls, text selection, platform-auth UI | Candidate H3 completion signal only, after separate scope review | Never on each PIN digit/password keystroke; never reproduce provider-owned feedback |
| Glossary / ordinary eligible actions elsewhere | Native taps, no explicit haptic | Candidate light activation after later review | No automatic instrumentation of every dialog or button |
| Entire Profile, avatars, achievements, profile switching | Mix of GestureDetector, Material, tooltip feedback | **Preserve existing; no new haptics** | Explicit protected exclusion |
| Floating Home navigation, including drag/lens/search-nav variant | Native sound; tooltip path in applicable variant | **Preserve existing; no new haptics** | No generic route-change listener or navigation selection service hook |
| Reader page wheel | Explicit intentional Android selection tick | **Preserve existing** | Do not route through new service or change tick count/rate without separate approval |
| Page Curl, Vertical Flow, comic magnifier, zoom/pan, narration/progress | Reader mechanics; native tooltip path where applicable | **Preserve; no new haptics** | None on drag/zoom/frame/progress sync/page engine/narration |
| Ordinary reading, scrolling, animation settlement, auto-resume, live search | No new tactile signal needed | None | Never an animation-frame or passive-event pulse |
| Scheduled/badge/new-story OS notifications | Existing notification-channel behavior | Preserve separately | App touch setting does not alter notification permission, channel vibration, or delivery |

**Spring-button timing:** visual compression stays immediate on pointer-down. A new haptic, if later approved, occurs only after native gesture arbitration confirms activation and the existing guard accepts it. There is no down pulse plus up pulse. A cancelled drag can show and release the visual press but emits no new haptic. Long press has at most one recognition/confirmation event; no hold timer, repeating pulse, or animation-frame cue.

## 4. Proposed reusable service and mockable API

One future `BalnaduHapticService` owns all **newly introduced** signals. Keep it separate from `SpringPressFeedback`, animation controllers, GetX rebuilds, theme rendering, route observers, global pointer listeners, and shared reader widgets. Inject it through the existing app service registration pattern only after H1 approval.

Proposed interface sketch (documentation only; these types do not exist in production):

```dart
enum BalnaduHapticSignal { activation, selection, success, warning }

abstract interface class BalnaduHapticDriver {
  Future<void> play(BalnaduHapticSignal signal);
}

abstract interface class BalnaduHapticClock {
  Duration get elapsed; // monotonic, fakeable; not wall-clock DateTime
}

abstract interface class BalnaduHapticPolicy {
  bool get enabled;          // proposed local preference
  bool get platformAllowed; // false for Web and unsupported hosts
}

abstract interface class BalnaduHaptics {
  void activated({required Object eventToken});
  void selectionChanged({required Object eventToken});
  void succeeded({required Object eventToken});
  void warned({required Object eventToken});
  void setEnabled(bool enabled);
}
```

`BalnaduHapticService` implements the public interface using an injected policy, driver, monotonic clock, and bounded token cache. A Flutter driver maps activation to `lightImpact`, selection to `selectionClick`, and optional status signals to the SDK's real `successNotification` / `warningNotification`. No default `mediumImpact`, heavy impact, custom waveform, or repeated pattern is needed. A fake driver records signal requests and can throw synchronously, fail asynchronously, or stay pending; a no-op driver handles Web/unsupported hosts without any platform calls.

The service's public methods return `void`: consumers must not await a haptic before navigation, settings changes, dialogs, or saving. Internally the service catches both synchronous driver exceptions and asynchronous Future errors. `Future<void>.sync(() => driver.play(signal))` with an attached error handler is one possible implementation boundary; `unawaited` alone does **not** swallow a platform exception. Failures are optional debug diagnostics, never snackbars, retries, or user-facing errors. Do not catch or replace the application's original action exceptions inside a haptic wrapper.

Support is a distinction between **platform eligibility** and **physical availability**. Built-in Flutter cannot truthfully report hardware support, whether a pulse occurred, system-disabled state, or precise strength. On native Android the initial support status should be “system managed / hardware availability unknown”; on Web/desktop it is “unavailable.” Do not vibrate just to detect support. Optional future capability queries must be cached off the interaction path and must not gate navigation.

## 5. Duplicate prevention, rate limits, and lifecycle

1. **One owner per action.** Hook the confirmed native callback or accepted semantic state change, never both it and a wrapping parent. A theme card gets a selection tick instead of selection tick plus generic light impact. Nested Search Read Comic and main-card actions remain distinct and cannot both activate from the same tap.
2. **Tokenize the accepted event.** Create one opaque event token at the accepted action boundary and pass it through any relevant layers. A short bounded cache (proposal: at most 128 tokens, 2-second expiry) drops repeated delivery of that event. Do not store child names, story text, account IDs, or analytics merely to deduplicate vibration.
3. **Actual value changes only.** Old==new, disabled/loading, parent-language-lock rejection, failed guard, duplicate route rejection, cancelled gesture, and automatic restore/reload/sync produce no new signal.
4. **Drop excessive signals; never queue.** Proposed initial normal/selection global spacing: **120 ms minimum**. Optional status signal spacing: **500 ms**. These are reviewable starting limits, not claims about physical device duration. The most recent accepted request can be dropped during cooldown while its original UI action still runs. No delayed buzz after navigation, backlog, or replay of failed calls.
5. **Completion ownership.** For an import/save, choose an operation-completion cue rather than an activation cue plus an almost immediate success cue. Failed/cancelled operations never report success. Use a distinct accepted semantic operation token if a genuinely separate later event warrants one; suppress stale completion feedback after the interaction context is gone.
6. **No animation coupling.** No `addListener`, animation status callback, rebuild, pointer-move callback, page-progress stream, slider update, or scrolling notification starts new service pulses.
7. **Lifecycle and preference changes.** Turning Off takes effect synchronously for new requests and drops pending app-owned work. There should be no queue. A pulse already accepted by the OS cannot be recalled using these Flutter APIs; do not promise immediate physical cancellation. Turning On remains silent until the next eligible deliberate action. Pause/route invalidation drops stale app-owned completions.
8. **Protected haptics stay separate.** Do not intercept `SystemChannels.platform` globally, change Flutter's global `Feedback` behavior, or gate the existing page wheel. No haptic migration of locked controls is included in H1–H3.

The 120 ms limit must not throttle callbacks, reject fast taps, debounce filters, change animation interruption, or delay navigation. It limits optional tactile requests only.

## 6. Future Settings preference

Propose **Haptic Feedback — On / Off** as a simple switch in a small **Feedback** subsection after Narration and before Notifications. Its role differs from reading layout and from scheduled-notification vibration. Use the existing Settings row/switch style and translated Kannada, Hindi, and English labels; no new setting or section is added in Step 3.

| Decision | Recommendation / current architecture |
| --- | --- |
| Proposed default | **Off**, pending user approval, for a quiet opt-in rollout to children and sensitive users. Existing protected/native/notification feedback is preserved regardless. |
| Persistence scope | Device-local, app-install preference shared by local profiles; the caregiver's tactile comfort and hardware belong to the device, not portable story progress. Proposed key such as `device_haptic_feedback_enabled_v1` is only a name in this document. |
| Existing storage architecture | `SettingsService` uses GetX reactive state and SharedPreferences through `TrackedPreferences`; ordinary settings use profile-scoped `_key` (`settings_service.dart:129`). Device-local magnifier dock already uses a raw unscoped key and bypasses profile/cloud change tracking (`:64`, `:133–156`). Follow that pattern for a separately reviewed device preference, while leaving magnifier code unchanged. |
| Guest vs signed-in | Same device preference in both cases; login/logout/profile switch must not silently toggle it. No cloud request is needed. `CloudSyncService` explicitly keeps guest work local (`cloud_sync_service.dart:35`, `:80–90`). |
| Backup/cloud | **Exclude initially.** `SettingsService.exportBackupData` (`:300`) and `BackupService` (`:58–60`) export explicit portable keys; `cloud_local_store.dart:203–222`, `:317–326` uses an explicit field/tracking allowlist. Do not add this device key to those lists, reset it during profile restore, or change any schema in Step 3. A reinstall defaults Off unless device-local storage survives. |
| System preference | Android system touch-feedback permission/setting wins. On means “allow supported new app feedback,” never “force vibration.” Do not bypass OS settings or change notification channels. |
| Unsupported hosts | Show a truthful “Unavailable on this device” explanation/disabled control in the future design, preserving the stored preference. Built-in APIs cannot identify every Android device without hardware, so do not label Android hardware “confirmed supported.” |
| Active interaction | Off blocks subsequent optional service calls immediately; On makes no demonstration pulse. An accepted physical OS pulse may finish. No spring, callback, reader, or notification is changed by the preference. |

**Scope requiring review:** a setting labeled simply “Haptic Feedback” may be understood as silencing every vibration. That would conflict with preserving the protected page wheel, native text selection/tooltips/time picker, the keyboard, and OS notifications. H1 should label the explanatory text clearly: it controls **new app touch feedback**; system/keyboard/notification feedback remains system-managed. If the desired setting must silence or migrate the page wheel or other locked controls too, obtain separate explicit approval before implementing that broader contract. This plan does not silently expand the setting's authority.

## 7. Tests, accessibility, and performance acceptance criteria

Foundation unit tests should cover the fake driver's exact signal count, Off/default behavior, unsupported Web no-op, actual-change versus old==new semantics, same-token deduplication, bounded-cache expiry, monotonic 120/500 ms gates, rapid taps, missing-plugin and platform exceptions, synchronous throws, and a driver Future that never completes. Navigation/callback completion must not depend on the driver resolving.

Production-widget tests should confirm: one haptic per accepted action, no press-down pulse, scroll/drag cancellation emits zero, disabled/loading emits zero, parent lock emits zero, same selected value emits zero, a nested card action fires only its own callback, keyboard/semantics behavior stays native, and asynchronous save failure never emits success. Keep Step 1/2/3 spring tests and all locked readers/navigation/Profile regressions. Snapshot/code checks should keep existing protected haptic source unchanged.

Reduced motion and tactile preferences are independent. Do not automatically force haptics On when motion is disabled or force them Off solely because scale feedback is removed. Test all four combinations of motion allowed/reduced and new haptics On/Off. Visual labels, focus/selected semantics, errors, and completion messages remain sufficient without sensation; no information may be conveyed only by vibration. Screen readers and the operating system may supply their own cues, so physical TalkBack tests must check for unnecessary duplication. Keyboard typing and normal scrolling remain free of new haptics.

Dispatch at a deliberate action/semantic boundary only. No animation or platform request per frame, no continuous effect, no repeated hold feedback, no polling on the UI thread, no extra blur/glow/lighting, no retry loop, and no new dependency. A small bounded cache and monotonic clock make work constant and predictable. Existing visual spring parameters remain 0.97 press, mass 1, stiffness 900 / damping ratio 1.0; release target 1.0, stiffness 500 / ratio 0.78. Those numbers do not define haptic amplitude or duration.

Physical acceptance requires an Android phone with system touch feedback both enabled and disabled; ideally test two manufacturers/motor types, API 24–29 and API 30+ if available. Check gentle intensity, audio buzzing, reduced-motion combinations, TalkBack, rapid repeated taps, pointer cancellation, app backgrounding, haptic toggle changes, navigation latency, battery/performance sanity, and absence of pulses on passive reading. No FPS, latency, battery, haptic quality, or manufacturer-consistency claim can be made from this documentation audit. Web tests must verify zero driver/platform calls and unchanged actions on both desktop and Android browsers.

## 8. Phased roadmap

| Phase | Deliverable | Exit criteria | Explicit exclusions |
| --- | --- | --- | --- |
| **H1 — Foundation** | Service, injected Flutter/no-op/fake drivers, platform guard, bounded dedup/rate policy, reviewed device preference and translated opt-in/out UI | Unit tests pass; defaults/scope approved; no-op Web and exception isolation proven; local storage does not enter backup/cloud | No global widget instrumentation; no page-wheel/nav/Profile/reader haptic migration; no stored-data/schema change without review |
| **H2 — Ordinary buttons** | Explicit reviewed hooks for Story Detail, eligible Home cards/menu, All Stories, Search, eligible Settings actions | One light impact per accepted activation; immediate original callbacks; zero on disabled/scroll-cancel; all visual springs unchanged | Home navigation, Profile, readers/page engines/wheel/magnifier/zoom/narration/progress remain excluded. Step 1/2 callback changes for haptics need approval before this phase. |
| **H3 — Semantic actions** | Actual selection/value-change cues; optional successful-save and warning cues | One semantic cue replaces generic button cue; old==new/reload/restore silent; completion reflects actual result; no heavy response for children's mistakes | No provider-auth/OS notification duplication, native time-picker/IME interception, protected reader feedback, or broad shared-widget hooks |
| **H4 — Device verification** | Android hardware assessment, system-disabled test, cross-model check when possible, accessibility, battery/performance sanity, cancellation/rapid taps, Web no-op | Device evidence recorded honestly; feel judged gentle; navigation unaffected; unsupported/disabled behavior verified; otherwise release remains pending | No strong/continuous demonstrations; no scope expansion to locked controls just to test the service |

H4 is a release gate for newly added production haptics, not something a successful host test or Web build replaces. Each phase is future work and requires a separate implementation request; **this Step 3 task stops at this plan**.

## 9. Protected exclusions and decisions requiring approval

The entire Profile screen, Home navigation dimensions/materials/animations/gestures/feedback, Page Curl, Layered Manuscript Vertical Flow, compact glowing page wheel, floating comic magnifier and its in-book bounds, artwork zoom/pan, narration/progress, reader style/language shared paths, and all approved Step 1/2 visual behavior remain protected. Do not modify them via global listeners, shared-service side effects, routing observers, platform-channel interception, or theme/Feedback overrides. No story text, Jain illustrations, account/authentication behavior, profile records, backup data, themes, or production haptic code changes are authorized by this document.

Review these decisions before H1/H2 work:

- Default Off versus On, caregiver/profile scope, and clear setting wording while protected/native/notification haptics remain independent.
- The exact H2 control list; Story Detail and Home/All Stories additions would be new haptic work on already-approved visual implementations, not an implicit Step 3 change.
- Whether success/warning effects feel suitable on the actual supported phones; API 24–29 silence is preferable to an unreviewed stronger fallback.
- Whether optional 120 ms/500 ms limits are appropriately restrained during actual child interaction; they must never alter callbacks.
- Whether broader support detection or a native integration has a demonstrated need. No plugin, stronger waveform, new permission, or schema migration is recommended now.
- Whether the setting should ever govern existing page-wheel feedback. That explicitly requires reopening the protected-component decision; it is excluded from the initial service.

**Audit verification status:** source and installed SDK/dependency APIs inspected; official Android documentation checked. This is not a hardware haptic test, production service implementation, or permission to start H1. Production haptics changed during Step 3: **NO**.
