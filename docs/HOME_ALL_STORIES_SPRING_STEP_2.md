# Step 2 — Home and All Stories spring feedback

This step reuses the approved production `SpringPressFeedback` unchanged. No second animation system, dependency, physics retuning, layout redesign or navigation replacement was introduced. Step 1, Motion Lab, Profile, the Home navigation bar/rail and reader engines remain unchanged. No commit, push or deployment was performed.

## Actual tree and scope

Home contains a spotlight card, an Explore wrap of story cards, a horizontally scrolling continuation shelf, and a top utility-menu button. Its main content scrolls vertically. All Stories is the separate `AllStoriesPage` class in `search_tab.dart`; it uses a vertically scrolling `ListView.separated`. There are no category chips or filters on either of those surfaces.

**There is no View All button on Home.** The existing `discover_view_all` action belongs exclusively to Search. The request also explicitly excludes Search. That entry button and its filtering state are therefore preserved; its existing All Stories route is tested. A scope clarification was offered while independent work proceeded, with preserving Search as the default. No new Home navigation entry was invented.

## Controls classified before editing

| Control | Classification | Step 2 decision |
| --- | --- | --- |
| Home spotlight / featured story | Safe, no existing scale animation | Wrap full existing banner surface |
| Home Explore story cards | Safe, no existing scale animation | Same private banner integration |
| Home Continue Reading story/comic cards | Safe with scroll arbitration checks | Same banner integration; preserve original saved-progress actions |
| Home top utility-menu button | Safe ordinary native control | Wrap original glass + IconButton locally |
| All Stories list tiles | Safe with vertical-scroll cancellation | Wrap only the All Stories call site; observe original native InkWell states |
| Home floating navigation / rail | Locked and already animated | No source, wrapping, behavior or tuning changes |
| Profile switch/menu destinations, Profile UI | Locked or unrelated | Preserve existing interactions; no menu-entry changes |
| Shared language popup | Gesture-sensitive shared control | Exclude; avoid affecting readers/settings |
| Shared page-header back control | Shared outside this scope | Exclude; do not alter global header/glass APIs |
| Search View All / cards / filters / typing | Explicitly excluded | Preserve; verify existing route/filter behavior |
| Legacy `story_card.dart` | Not used by current Home | Exclude |
| Story Detail, readers and Motion Lab | Locked / approved earlier work | Preserve |

The four installed skills were read and applied: apple-design, animate, emil-design-eng, animation-performance. Motion serves direct feedback on deliberate story selection. No ambient animation, extra haptics, lighting, glow, blur or shadow changes were added.

## Production files changed

- `lib/widgets/home_story_cards.dart`: wrap private `_BannerSurface` in `SpringPressFeedback.builder`; attach its supplied state controller to the original InkWell. This covers `HomeSpotlightCard`, `HomeLandscapeStoryCard`, and `HomeContinuationCard`, with the existing art, scrim, rim, shadow, typography and progress inside one transform.
- `lib/screens/home_screen.dart`: wrap only the top `home_utility_menu_button` glass surface and connect its IconButton state controller. The HomeController, navigation instantiation, navigation rail and bottom navigation remain untouched.
- `lib/widgets/story_list_card.dart`: add optional `WidgetStatesController? statesController`, default null, forwarded to the existing InkWell. This is native state observation only; the shared widget does not choose or enable motion globally.
- `lib/screens/search_tab.dart`: import the existing spring component and wrap the `StoryListCard` call site inside **AllStoriesPage only**. SearchTab, SearchTabController, `_SectionHeading`, View All and filters are unchanged.

## Before / after review

| Before | After | Why |
| --- | --- | --- |
| Native Material activation on Home cards | Same native InkWell plus visual-only wrapper | Immediate feedback without a competing recognizer |
| Banner art, scrim, glass border and shadow | Same complete subtree inside one scale transform | Make the card feel like one object |
| Independent story/comic continuation state | Same identity, text, progress and route callbacks | Preserve saved-page behavior |
| All Stories tile with original tap callback | Same tile plus opt-in state observation at the page call site | Limit scope to All Stories |
| Existing Home navigation with its own motion | Identical navigation widget/source | Avoid layered bounce and preserve approved behavior |
| Shared/default StoryListCard use | State controller defaults to null | Avoid indirect changes in other consumers |

## Motion and accessibility

All integrated surfaces use the unchanged Step 1 specification: press scale **0.97**, mass **1**, press stiffness **900**, damping ratio **1.0**; release stiffness **500**, damping ratio **0.78**, returning to **1.0** with restrained overshoot. Real Flutter spring simulations retain live value and velocity, and snap to the exact endpoint at the existing .001 tolerances. No different large-card scale was introduced without evidence.

`Transform.scale(transformHitTests: false)` preserves logical hit bounds and layout. The complete original card/widget remains the static `AnimatedBuilder.child`, so the animation does not rebuild the art or layout per frame. Existing blur/shadow parameters are not animated.

Native InkWell/IconButton state observation returns feedback when gesture arbitration cancels a tap. The wrapper adds no tap recognizer and never invokes callbacks. A vertical drag or horizontal continuation swipe can start on a card, cancel its press, and scroll without navigation. Spring release never delays valid activation.

System reduced motion removes scale feedback; native ink/focus/semantics remain. Keyboard activation stays native and does not start a scale animation. Original localized labels, icon roles, callback conditions and hit targets remain unchanged. There were no disabled/loading states to invent on these eligible controls; native disabled-state suppression remains provided by the existing wrapper.

## Evidence

Actual Flutter gallery: `.codex-review/home_all_stories_spring/index.html`.

The capture harness uses production HomeScreen and AllStoriesPage, real story artwork and fonts, mock test progress, and pointer-driven frames. Baseline images were captured before the production edits. Light/dark fixtures include empty/new progress, a two-journey continuation shelf, exploration content, the All Stories list and the existing Search View All entry. The navigation bar is separately cropped and compared before/after.

Recorded press returns use pointer cancellation to keep the original screen visible. Valid activation still navigates immediately. Scroll-cancellation samples use actual pointer drags. Existing Search View All captures show its original Material feedback, and are not presented as a new spring integration.

Animations contain sampled real Flutter frames; they are not mockups, interpolated animation, Android recordings, or FPS measurements. Final exact pixel/geometry comparisons and tests are recorded below after validation.

## Validation

Production-specific tests cover Home card press/release, continuation resume, native scroll cancellation in both axes, callback correctness, reduced motion, localization/themes and locked navigation isolation. Existing Home, Search/All Stories, shared story-card, navigation, Profile and Story Detail tests provide regression coverage through the complete repository test run.

- Focused Step 2 tests: **15 passed** (38s), including **96** Home/All Stories fixtures across eight palettes, two modes and three languages at 320dp.
- Real Home and All Stories vertical drags and nested horizontal shelf swipes cancel navigation and return scale to 1.0.
- Story index 2 and comic index 3 resume positions were verified independently.
- Valid story selections, utility menu, native keyboard activation, rapid taps and edge hit bounds pass.
- Existing View All route preserves its selected Search filters; no spring is added to that excluded button.
- The navigation cluster and Profile contain no added wrapper ancestors/descendants.
- Final full analyzer (including new tests/capture tools): **no issues found** (262.4s).
- All **12** corresponding full resting screenshots compare at **zero changed RGB pixels**: eight Home views (light/dark default, Explore scroll, continuation shelf first and second), two All Stories, and two unchanged Search View All entry screens.
- Full repository `flutter test --no-pub`: **955 passed, 333 skipped, no failures** (9m02s). This run covered the existing Home/localization, All Stories/Search, shared card, navigation, Profile and Step 1 regression suites. The new Step 2 test file was run separately: **15 passed**.
- The previous Account font-loading failure **did not recur**. Some existing reader review fixtures log font diagnostics, but no test failed; skipped cases are not counted as validation.
- `git diff --check`: **passed**.
- Protected-source comparison: **11 identical files/sections**, including `GlassNavCluster`, the complete HomeController/HomeScreen navigation tree, Profile and reader implementations. See `protected_source_comparison.json`.
- Four separate Home navigation crops (390×92 including shadow): **zero changed pixels** before/after. Corresponding before, after and diff PNGs are included in the gallery.
- All twelve post-cancel card/button settled comparisons: **zero changed pixels** against the resting fixtures.
- Original target bounds match for all baseline controls. Full resting image comparisons checked **3,949,920 pixels** with zero differences.
- Evidence capture tests: main after batch **6 passed**; fully decoded All Stories refresh plus utility captures **4 passed**.
- Gallery packaging complete: **18** sampled real-frame GIFs, including vertical Home cancellation, horizontal continuation cancellation and All Stories list cancellation. Existing View All Material feedback is explicitly labeled unchanged.

## Hardware and remaining risk

`flutter devices` reported Windows, Chrome and Edge only. No physical Android target was attached, so Android hardware verification is pending. Host tests/rendered frames do not prove Android raster performance or TalkBack behavior. No device frame-rate claim is made. Large artwork surfaces are transformed as one cached widget subtree, but GPU/image-layer costs should still be profiled on a mid-range Android device before broader rollout.

This task stops after Step 2. Search, Settings, About and other screens are not new integration targets.


Reproduce using the existing SDK:

```powershell
$flutter = 'C:/Users/Lenovo/Documents/Codex/2026-10-21/files-mentioned-by-the-user-aashraya/work/flutter-sdk/bin/flutter.bat'
& $flutter --no-version-check test --no-pub test/home_all_stories_spring_feedback_test.dart
& $flutter --no-version-check test --no-pub tool/home_all_stories_spring_review_test.dart --dart-define=HOME_SPRING_PHASE=after
python tool/package_home_all_stories_spring.py
& $flutter --no-version-check analyze --no-pub
& $flutter --no-version-check test --no-pub
git diff --check
```

Additional Step 2 files: `test/home_all_stories_spring_feedback_test.dart`, `tool/home_all_stories_spring_review_test.dart`, `tool/package_home_all_stories_spring.py`, and this report. All previous Step 1/Lab/unrelated uncommitted work remains present.
