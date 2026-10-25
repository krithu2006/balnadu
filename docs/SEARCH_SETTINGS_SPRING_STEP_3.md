# Step 3 — Search and Settings press feedback

Step 3 reuses the existing production `SpringPressFeedback` and its approved physics. It adds visual touch feedback only to eligible existing Search and Settings controls. The appearance at rest is preserved. No production haptics, preference, storage schema, dependency, story content, authentication, navigation redesign, or new UI was introduced.

The haptic roadmap is **plan only**, in `docs/BALNADU_HAPTIC_FEEDBACK_PLAN.md`. The portable archive includes its full contents as `HAPTIC_FEEDBACK_PLAN.md`.

## Scope and baseline

The baseline Git commit is `07d91fba4c4e6df3a9c3a07805d220d30d071f20`, branch `main`. Steps 1 and 2 were already committed there; the working tree was clean before Step 3. A file-hash manifest was captured before any production edits. Four installed skills were read: apple-design, animate, emil-design-eng, and animation-performance; principles are translated into native Flutter, without web widgets or another animation package.

## Search controls

| Existing control | Exact implementation | Before / after interaction | Preserved behavior |
| --- | --- | --- | --- |
| Every result/discovery story card | `_DiscoverStoryCard`, `discover_story_<story id>` | Before: original Material tap. After: original full border/artwork/scrim/text surface compresses on pointer-down and springs back on release/cancel. | Main card still opens `StoryReaderScreen` for that story, immediately, at existing saved progress. |
| Existing View All | `_SectionHeading`, `discover_view_all` | Original native TextButton now inside a visual wrapper with its native states controller. | Same `Get.to(() => const AllStoriesPage())`; correct destination verified. No existing routing bug was found or changed. |
| Every virtue, character and festival filter pill | `_DiscoverChip`, `discover_chip_<tag id>` | Whole original glass pill compresses; existing selected-color animation remains. | Independent multi-select logic, IDs, ordering, selected state and callback remain unchanged. No magnetic segmented selector. |
| Clear-search suffix action | `_SearchField`, `discover_clear_search` | Only the original IconButton scales. | Same clear callback; text field controller, focus, input, decoration and result filtering remain untouched. |

The result card contains a separate Read Comic badge (`discover_comic_<id>`) whose existing child InkWell opens `ComicReaderScreen`. No second nested spring wrapper was added to that badge, avoiding compounded transforms and competing press systems. The surrounding card may react to initial pointer-down, but native gesture arbitration remains authoritative. The comic callback still executes once and never opens the prose reader.

Search's header language control, live text field, result rail/list structure, scroll physics, empty state and passive section chevrons are intentionally unchanged. Existing Step 2 `AllStoriesPage` wrapping is unchanged. No debounce, query/filter logic, ordering or keyboard behavior was altered.

## Settings controls

| Existing control | Exact implementation | Step 3 change |
| --- | --- | --- |
| Color-theme picker entry | `settings_color_theme` ListTile | Wrap original Material/ListTile; observe native states; same bottom-sheet callback. |
| Eight palette cards | Settings-only `ThemePicker(enablePressFeedback: true)` / `_ThemePreview` | Original whole preview card scales; same immediate theme callback and selected semantics. |
| Theme picker Done | `theme_picker_done` | Wrap original ElevatedButton; same close callback. |
| Language trigger and Kannada/Hindi/English popup rows | Settings-only `LanguageToggleButton(enablePressFeedback: true)` / `LanguageSelectorMenu` / `_LanguageMenuRow` | Trigger's original child scales inside the fixed native PopupMenuButton anchor; popup rows use native state controllers. Parent language lock remains authoritative. |
| Appearance options | `_ChoiceButton`, `settings_appearance_0..2` | Light/Dark/System choices use original native InkWells inside the spring wrapper. |
| Reading text size options | `_ChoiceButton`, `settings_text_size_0..2` | Same Small/Medium/Large preference callbacks; add press feedback only. |
| Line spacing options | `_ChoiceButton`, `settings_line_spacing_0..2` | Same existing spacing preference callbacks; add press feedback only. |
| Reading-style entry and two sheet options | `settings_reader_style`, Settings-only `showReadingStyleSelector(enablePressFeedback: true)` | Same stored preference and original sheet navigation; reader-options branch remains unchanged. |
| Narration gender options | `_ChoiceButton`, `settings_voice_<gender>` | Original value-selection callback and native selected appearance retained. |
| Test/stop narration preview | `_ActionButton`, `settings_test_voice` | Original preview callback and dynamic icon/label retained. |
| Export, Import, Clear cache, Reset progress, About entry rows | Local `_ActionButton` | Original row surface gains native-state press feedback. Original handlers, confirmations, file operations, routing and completion behavior are unchanged. Tests do not perform destructive actions on real user data. |
| Existing daily-reminder time link | `_NotificationCell`, `settings_daily_reminder_time` | Only the existing time-link InkWell gets feedback; same native time-picker callback. The adjacent Switch and picker internals remain unchanged. |

Shared `ThemePicker`, `LanguageToggleButton` / `LanguageSelectorMenu`, and `showReadingStyleSelector` have opt-in flags defaulting to **false**. Only Settings passes true. This preserves existing reader, Home, Profile and other callers. The native popup anchor remains fixed while its visual child scales.

There are 35 eligible Settings instances when conditional rows and popup/sheet options are counted. The archive's 152-row controls matrix enumerates each evaluated Search tag/story, Settings value/action and protected exclusion, with verification scope stated per row.

## Intentionally excluded Settings controls

- Native switches: dyslexia font, audio narration, autoplay, daily reminder, streak warning, badge notifications and new-story notifications.
- Narration speed/pitch sliders and native time-picker dial/text controls.
- Theme gallery's existing native light/dark preview SegmentedButton.
- Advanced narration disclosure: already has coordinated rotation/size animation.
- Shared header/back controls, account/authentication section, and shared parent/profile UI.
- Import/reset confirmation dialogs, progress/loading dialog internals, native file/share dialogs, and OS notification settings control.

No new haptic setting, magnetic selector, expanding pill, floating control or decoration was added.

## Motion and implementation

| Phase | Target scale | Mass | Stiffness | Damping ratio |
| --- | --- | --- | --- | --- |
| Press | 0.97 | 1 | 900 | 1.0 |
| Release/cancel | 1.0 | 1 | 500 | 0.78 |

The existing component is unchanged. It uses a local unbounded controller and a real SpringSimulation, starting each retarget from current value and velocity. It does not wait for animation completion before invoking the original native action. Held-state gating prevents repeated starts; exact endpoint snapping returns to rest. No gentler large-card override was needed in the captured evidence.

`Transform.scale(transformHitTests: false)` keeps layout and logical hit bounds intact. Original child subtrees are cached in `AnimatedBuilder.child`; no added blur filter or animated shadow, color, border or size is driven each frame. Existing selection-color animations are preserved.

Material controls remain responsible for callbacks, semantics, focus, gesture arbitration and disabled behavior. Native states observation releases the spring when a scroll wins; raw pointer movement handles early cancellation. The language PopupMenuButton exposes no state-controller API, so only its original trigger child uses the simple wrapper; pointer cancellation/movement and the original native popup continue to own the interaction. Its locked state suppresses feedback.

System reduced motion removes scale feedback while preserving original native activation and focus feedback. Keyboard actions remain native and do not initiate a pointer spring. Rapid tapping, disposal and unchanged edge targets are covered by the reusable component regressions plus new focused cases.

During implementation, focused tests found and corrected an integration issue: the reading-style row's observable value was initially read inside the new deferred builder, outside GetX tracking. It is now captured in the original Obx closure before building the wrapper. Several lazy-list test/capture fixtures also needed explicit scrolling before querying off-screen rows; the application was not changed to satisfy those fixture assumptions.

## Exact source files changed

1. `lib/screens/search_tab.dart` — only private Search controls described above; existing controller/filter/AllStories logic is unchanged.
2. `lib/screens/settings_screen.dart` — local eligible controls and Settings opt-in call sites; stable test keys added where needed.
3. `lib/widgets/theme_picker.dart` — default-false opt-in for preview cards and Done.
4. `lib/widgets/language_toggle_button.dart` — default-false opt-in for Settings trigger and popup rows.
5. `lib/widgets/reading_style_selector.dart` — default-false opt-in for Settings sheet options; reader branch preserved.

New project deliverables: `test/search_spring_step3_test.dart`, `test/settings_spring_step3_test.dart`, `tool/search_settings_spring_review_test.dart`, `tool/package_search_settings_spring.py`, `tool/build_step3_review_package.py`, `docs/SEARCH_SETTINGS_SPRING_STEP_3.md`, and `docs/BALNADU_HAPTIC_FEEDBACK_PLAN.md`.

The ZIP's `CHANGED_FILES.txt` and `VALIDATION_SUMMARY.json` enumerate the actual final changed/new files. No source from Steps 1/2 is reclassified as Step 3 work.

## Protection checks

Profile, Home navigation, Page Curl, Vertical Flow, compact page wheel, comic magnifier, reader zoom/pan, narration/progress engines, Step 1 Story Detail, Step 2 Home/All Stories, the spring component and Motion Lab remain unchanged. Content, illustrations, translations, palettes, authentication and settings-storage services are unchanged. Opt-in shared APIs are checked with default callers and the reader-options branch to prevent indirect propagation.

No production HapticFeedback call was added or changed. Existing page-wheel/native haptic behavior remains independent. See the complete haptic inventory and H1–H4 plan for proposed later work and approval decisions.

## Visual evidence and comparison

The archive contains real production Flutter renders using identical 390×844 mock-data fixtures, actual fonts and story artwork in Signature light/dark. Baselines were captured before production edits. Screens include Search idle/filter/query/View All destination, Settings top/language popup/theme picker/ordinary-action area, pressed controls and return states.

All **16 resting before/after images compare at zero changed pixels** across **5,266,560 pixels**. Original target geometry is identical. Search-hosted Home navigation crops also compare at **zero changed pixels** across **71,760 pixels**. All **14** press/cancel-return comparisons return to identical pixels. Scroll-cancellation end frames are not expected to match the initial screen because content has actually scrolled.

The portable gallery uses only relative image references. GIFs contain actual sampled Flutter frames (33ms test-clock steps), not interpolated mockups or Android video. Recorded returns use cancellation to keep the real screen visible; valid action/navigation and persisted selections are tested separately. No FPS claim is made.

## Validation results

Final checks used the existing Flutter 3.47.7 / Dart 3.13.5 SDK. No dependency installation or update was performed. Results below are completed runs, not estimates; the focused tests are also included in the full-suite count.

| Check | Actual result |
| --- | --- |
| `flutter --no-version-check analyze --no-pub` | Passed, exit 0; **No issues found**, 264.2 seconds. |
| Search focused widget tests | **9 passed, 0 failed, 0 skipped**, exit 0, 33 seconds. |
| Settings focused widget tests | **12 passed, 0 failed, 0 skipped**, exit 0, 35 seconds. |
| `flutter --no-version-check test --no-pub` | **991 passed, 0 failed, 333 skipped**, exit 0, 10m44s. Skips are reported as skips, never as passes. Existing opt-in review capture tests are among the suite's conditional tests. |
| Final visual captures outside `test/` | **2 Search + 2 Settings captures passed**; final Settings rerun used the final popup-anchor/default-key implementation. |
| `flutter --no-version-check build web --release --no-pub --output=.codex-review/search_settings_spring/web_release` | Passed, exit 0; release output produced, 108.0 seconds. |
| `git diff --check` | Passed, exit 0. |
| Protected-source comparison | All 1,067 baseline files checked; exactly five allowed production files changed, zero unexpected changes; all 137 protected library files byte-identical. Shared protected sections within changed files also match. |
| Android hardware | **Not available / pending**. Detected hosts: Windows, Chrome and Edge. |

The Web build's automatic Wasm dry run reported three `invalid_runtime_check_with_js_interop_types` warnings in the unchanged `flutter_tts` 4.2.5 dependency (`flutter_tts_web.dart`, lines 104, 105 and 107). The standard release Web build succeeded; a Wasm release is not verified. Dependency source and version were not changed.

Search tests exercise main-card and nested-comic routes, View All and back with retained filters, live typing/clear, vertical-card and horizontal-filter scroll cancellation, rapid taps, native keyboard activation, reduced motion, and palette/mode/locale fixtures. Settings tests exercise native menu/option callbacks and persisted values, reading styles, all eight themes, language locking, unchanged switch/slider types, scroll cancellation, rapid taps, reduced motion, and default-off shared integrations. Representative shared-component coverage is distinguished from individual control activation in the controls matrix. Destructive user-data operations and real authentication/cloud/file-provider integrations were not executed against user data.

There are no failed tests requiring an isolated recheck in the final full run. Earlier intermediate fixture and GetX integration failures were resolved before these final runs; preliminary analyzer/build processes interrupted during resource contention are not counted as results. Machine-readable results and concise final logs are included in the archive. Screenshot sampling does not measure Android FPS or certify TalkBack behavior.

## Haptic plan and remaining limitations

`HAPTIC_FEEDBACK_PLAN.md` audits explicit app calls, framework-native tooltip/text-selection/time-picker feedback and notification vibration defaults. It proposes a mockable service, confirmed-action timing, deduplication/rate limits, safe unsupported-platform behavior, a device-local default-Off preference for future review, and phases H1 Foundation, H2 Ordinary actions, H3 Semantic events, H4 Device verification. No part of that production architecture or setting was implemented here.

No Android device is attached (`flutter devices`: Windows, Chrome, Edge). Android physical touch, haptics, TalkBack and raster performance remain pending. The Web build validates compilation, not physical vibration or Android frame rate. Native/system feedback is not globally silenced by any future service proposal; that preference scope/wording requires user review. The shared popup trigger uses the simple wrapper limitation described above rather than a new recognizer.

Step 3 stops here. No commit, push, deployment, dependency installation or subsequent rollout step is performed.
