# Step 4 — About, Help and FAQ spring feedback

Step 4 adds local press feedback to existing About actions and FAQ headers using the unchanged production `SpringPressFeedback`. At the user's additional request, eight practical FAQs with solutions were appended in English, Hindi and Kannada. Existing FAQ entries and contributor content remain unchanged. No production vibration, settings, dependencies, shared animation APIs or protected-screen changes were introduced.

## Baseline and scope

Baseline commit: `07d91fba4c4e6df3a9c3a07805d220d30d071f20`, branch `main`. Steps 1 and 2 were committed there. Step 3 was already uncommitted: five modified Dart files and seven new project files were present before this task. Their initial contents were hashed and must remain unchanged; they are not Step 4 changes. The Step 3 ZIP is also preserved.

The four required skills were read and applied: apple-design, animate, emil-design-eng and animation-performance. These are occasional touch interactions serving **feedback**. Flutter's existing transform-only spring provides immediate, interruptible press response without another animation system, animated blur, glow or layout decoration.

Help is the existing About **Help & Support** section and FAQ bottom sheet. There is no separate Help screen. About has no ordinary confirmation dialog to enhance: its failure messages are SnackBars, its FAQ uses native sheet dismissal, and licenses use Flutter's native LicensePage. No new dialog or control was invented.

## Exactly what changed

| Component / exact class | Before | After | Preserved behavior |
| --- | --- | --- | --- |
| Three contributor links, `_ContributorRow` | Original native InkWell and outer link semantics | Entire existing row within a local `SpringPressFeedback.builder`; original InkWell observes its supplied states controller | Kritharth Jain, Pranith D Jain, Akarsha B. Jain: exact order, portraits/crops, roles, destinations and `LaunchMode.externalApplication`; original semantic callback |
| FAQ entry, `_AboutRow` / `about_faq` | Original InkWell opens existing FAQ sheet | Same existing row compresses on pointer-down | Same modal-sheet route and dismissal |
| Contact Support, `_AboutRow` / `about_contact` | Original support mail action | Original row gets the same spring | Same email address, localized subject and mail-handler behavior |
| Report an Issue, `_AboutRow` / `about_report` | Original problem-report mail action | Original row gets the same spring | Same localized report subject and failure handling |
| Share Balnadu, `_AboutRow` / `about_share` | Original share action and in-flight guard | Original row gets visual-only press feedback | Existing Android installed-APK preparation, split-package failure, share origin and other-platform text sharing are unchanged |
| Open-source licenses, `_AboutRow` / `about_licenses` | Original `showLicensePage` action | Same row gets spring feedback | Same app name/version and native license route/back behavior |
| Twelve FAQ headers, `_FaqItemState` / `about_faq_header_settings_faq_q1..12` | Four existing custom InkWell headers with 180ms rotation/crossfade expansion | Each original-style header has a local spring; eight added localized question/answer entries follow the original four | Native header owns the toggle. Answer text stays outside the press transform; original 180ms expansion behavior is unchanged |

There are **20** eligible active controls including the twelve FAQ headers: three contributor links, five About actions and twelve FAQ headers. The About page has eight wrappers before opening FAQ; the sheet creates twelve more. The shared back button is not part of that total.

Only About-local implementations were wrapped. `_AboutRow` returns its original contents directly when `onTap` is null. No global button, header, glass or dialog widget was modified.

## Useful FAQ additions

The user explicitly requested useful questions and solutions, overriding the brief's content restriction for additive FAQ entries. Existing entries 1–4 and all existing translations remain intact. New entries 5–12 are localized in all three supported languages:

| Question | Solution provided | Local implementation checked |
| --- | --- | --- |
| How do I find a story or continue reading? | Search by title/character/virtue; clear query and selected filters if needed; use Home continuation cards for the active profile's saved story/comic page | `SearchTabController`, `_filterStories`, Home continuation callbacks, progress positions |
| Why is narration silent or using a different voice? | Check media volume, Audio Narration and Test voice; explain device/browser language-voice availability and gender fallback | Settings preview and `NarrationConfiguration` voice inventory/fallback |
| How can I make the text easier to read? | Larger reader text, relaxed spacing, dyslexia-friendly font and appearance choices; no progress reset | Existing Settings controls and preference setters |
| Can I change how story pages turn? | Settings → Reading Style, Page Flip or Vertical Flow; progress retained | Existing selector and stored reader preference |
| Why am I not receiving reading reminders? | Enable reminder and check time/notification permission; device restrictions may delay delivery; web reminders unsupported | Settings reminder handlers and `LocalNotificationService.isSupported` |
| How do I protect or restore my reading progress? | Parent-assisted JSON export; save before reinstall/data deletion; import may replace current progress/preferences; Clear Cache removes generated share images only | `BackupService`, import confirmation and `ShareImageCacheService` |
| Can I read without an internet connection? | Installed Android bundled stories/artwork work offline; voice support varies; sign-in/sync/external links require a connection; web offline loading is not guaranteed | Bundled story/assets, voice inventory and existing external/cloud services |
| How do I get help or report a problem? | Existing Contact/Report actions and email fallback; include version/device/language/reproduction steps; never send passwords or Parent PIN | Existing support URI and About version display |

These are guidance additions, not changes to readers, notifications, backups, profile behavior or cloud synchronization. New keys use a separate additive translation map; they do not override existing app translations. Localized copy has code and render checks; specialist human review of Hindi/Kannada wording remains useful.

## Motion, gestures and accessibility

The reused component is byte-identical to the baseline:

| Phase | Scale target | Mass | Stiffness | Damping ratio |
| --- | --- | --- | --- | --- |
| Press | 0.97 | 1 | 900 | 1.0 |
| Release/cancel | 1.0 | 1 | 500 | 0.78 |

No large-surface override was needed. The row's existing material, icon/text/portrait and rim move together. The FAQ answer is outside the press transform. Existing FAQ arrow rotation and answer crossfade are preserved rather than replaced.

The original InkWell continues to own activation, semantics, focus, long-hold and gesture arbitration. The wrapper adds no tap recognizer and invokes no callback. A valid tap runs immediately once; navigation or URL launch never waits for the spring. Raw pointer movement/native states release cancels feedback when scrolling wins. `transformHitTests: false` preserves logical bounds. Cached child subtrees avoid rebuilding row content per frame.

Reduced motion removes added press scaling while retaining native activation. Existing FAQ expansion behavior is not retuned; the report does not claim all pre-existing animation is eliminated by reduced motion. Keyboard and semantic activation remain native and do not initiate a pointer spring. Static rows have no disabled action to enable. Existing reusable-component disabled/loading/disposal checks provide the shared safety coverage; no artificial production state was invented.

## Deliberate exclusions

- Rate, Privacy Policy, Mission, Stories, Languages and Version rows have no active callback; they remain static.
- The About back control uses shared `FloatingPageHeader`/`RoundGlassBackButton`, which is used elsewhere; it remains unchanged.
- FAQ drag handle, modal barrier/back gestures, answer body, scrolling and expansion animations retain their existing behavior.
- Native LicensePage internals, OS browser/mail/share dialogs and SnackBars remain unchanged.
- Import/restore/reset/authentication/parent actions, quiz logic and reader controls are not altered merely because they contain buttons. Their risk and future scope are recorded in the remaining inventory.

## Production files and deliverables

Production changes:

1. `lib/screens/about_page.dart` — local wrappers, stable action/header keys, FAQ list extended from four to twelve.
2. `lib/services/language_service.dart` — import and three additive translation-map spreads only. Initialization, persistence and existing strings are unchanged.
3. New `lib/data/help_faq_translations.dart` — eight question/answer pairs in English, Hindi and Kannada.

Other Step 4 files include the focused widget tests, real-render capture/portable gallery tools, ZIP builder, this report and `docs/REMAINING_BUTTONS_STEP_4.md`. `CHANGED_FILES.txt` in the ZIP lists actual final changed/new paths separately from pre-existing Step 3 work. Ignored review output is kept under `.codex-review/about_help_spring/` and `.codex-review/share/`.

## Visual evidence

The archive contains 46 actual Flutter PNGs and 14 multi-frame GIFs using the same 390×844 English Signature light/dark fixtures, app fonts, contributor portraits and artwork. Baselines were captured before production edits. All ten pressed-state images were visually inspected; every PNG/GIF decodes. Recordings show real pointer-down, hold and cancellation returns; native scroll cancellation is also recorded. Normal taps and navigation are tested separately, so cancellation recordings do not imply delayed callbacks.

The **12 non-FAQ resting comparisons are identical: 0 changed / 3,949,920 pixels**. They cover About top, contributors, Help, legal rows, LicensePage destination and About after dismissing FAQ in both appearances. Contributor, FAQ-entry and license-row target bounds match. **Ten press/long-hold cancel returns have zero changed pixels.** Scrolling moves the viewport, so scroll end frames are intentionally not compared as unchanged resting layouts.

The eight added FAQ entries increase the existing min-sized sheet up to its existing maximum height. Its original header dimensions remain the same, but its position moves with the taller sheet. The FAQ's original four questions/answers are unchanged; the complete FAQ surface is not pixel-identical because of the requested content addition:

| Comparison, each of 329,160 pixels | Light changed pixels | Dark changed pixels |
| --- | --- | --- |
| FAQ collapsed | 233,082 | 217,708 |
| First original answer open | 229,937 | 208,746 |

The new fifth question and its full solution have separate after-only captures in both appearances. `SCREENSHOT_COMPARISONS.json` records exact pixels/geometry and distinguishes intentional FAQ changes. About has no Home navigation bar: **no Home navigation pixel comparison was performed in Step 4**. Its protection is supported by unchanged source hashes and regression tests, not an assumed screenshot match.

## Validation results

The existing Flutter 3.47.7 / Dart 3.13.5 SDK was used without installing or updating dependencies. The focused tests are also included in the full-suite count; counts should not be added together.

| Check | Actual completed result |
| --- | --- |
| `flutter --no-version-check analyze --no-pub` | Passed, exit 0; **No issues found**, 172.3 seconds |
| Focused About/Help widget tests | **13 passed, 0 failed, 0 skipped**, exit 0, 28 seconds |
| `flutter --no-version-check test --no-pub` | **1,004 passed, 0 failed, 333 skipped**, exit 0, 8m15s; existing conditional review captures are among the skipped tests |
| Real-render captures outside `test/` | Before: **2 passed**; final after: **2 passed**, zero failures |
| `flutter --no-version-check build web --release --no-pub --output=.codex-review/about_help_spring/web_release` | Passed, exit 0; release output produced, 111.6 seconds |
| `git diff --check` | Passed, exit 0 |
| Protected-source audit | **1,074** baseline files checked; **1,072** byte-identical, only the two allowed existing files changed; all **140** other baseline library files and all **12** prior Step 3 files unchanged |
| Android hardware | Not connected; Windows, Chrome and Edge detected; physical testing pending |

Focused tests cover each exact contributor URL/external launch mode, native mail/share payloads, one activation per valid tap, holds without early activation, pointer/scroll cancellation, FAQ toggle/rapid taps, native sheet barrier/back dismissal, licenses/back navigation, keyboard and button semantics, reduced-motion press suppression, static-row exclusions and unchanged header behavior. They cover all twelve FAQs in **48** palette/appearance/locale fixtures, and reach both ends of every new answer at 320px/390px in all three languages (**48** solution checks), using actual scrolling for text taller than the viewport.

Two preliminary focused failures were test-fixture issues, retained in `test_results/` for transparency: an Android target override needed resetting before Flutter's test invariant check, and a long-answer assertion incorrectly required an entire paragraph to fit in the viewport. The corrected test proves each end is reachable and the header can still close. Neither fix changed production behavior. Final focused and full runs passed. No unrelated final-suite failure required an isolated recheck.

The Web build's automatic Wasm compatibility dry run reported three `invalid_runtime_check_with_js_interop_types` warnings in the unchanged `flutter_tts` 4.2.5 dependency (`flutter_tts_web.dart`, lines 104, 105 and 107). The standard release Web build succeeded; a Wasm release is not verified. No dependency change or warning suppression was introduced.

## Protection and remaining rollout

Profile, Home/floating navigation, Page Curl, Vertical Flow, compact wheel, comic magnifier/popup/zoom, reader physics, narration/progress, authentication, cloud sync, palettes, story/comic text/artwork/translations and Steps 1–3 are protected. A baseline file-hash audit checks unchanged files and the additive-only translation integration; full-suite regressions check existing behavior.

The remaining-buttons inventory is a source audit, not authorization to modify those controls. Its **148 rows** include 20 Step 4 controls, 20 protected exclusions, and **80 future-review families**: 21 ordinary/outside-scope route or entry families and 59 state-sensitive families. Repeated controls are documented as families rather than an inflated runtime instance count. `REMAINING_BUTTONS_MATRIX.csv` distinguishes ordinary taps, already animated controls, protected controls, gesture-sensitive controls, destructive/state-sensitive actions and out-of-scope screens. Protected Profile/navigation/reader controls are excluded from future candidate counts. Suggested rollout order is pure navigation, utility/result routes, choice flows, then separately approved authentication/data work; details and risks are in `REMAINING_BUTTONS_STEP_4.md`.

## Haptic handoff and limitations

`HAPTIC_HANDOFF.md` describes possible later light feedback for accepted About links/help actions or real FAQ expansion changes after centralized service approval. No H1, H2, H3 or H4 work is implemented. No haptic calls were added to About or `SpringPressFeedback`, and the existing reader-wheel call remains untouched. Step 4 does not select a default On/Off preference.

Physical Android touch, TalkBack, external browser/mail/share provider integration and raster performance require a device. Tests use recorded/mock platform calls and actual Flutter host rendering; they do not send emails, launch real contributor pages or share user data. GIFs are sampled real frames, not physical-device FPS evidence.

No commit, push or deployment is performed. Step 4 stops here.
