# Balnadu Motion Lab

Stage A is isolated in `lib/dev/motion_lab/`. Stage B is recommendations only. The normal `lib/main.dart` and all production screens/widgets remain unchanged. There are no added dependencies, storage writes, Firebase initialization, or live reader actions. The explicit development entry point rejects profile/release execution.

## Try it

Use your existing Flutter SDK (the saved Android SDK property referred to an SDK that no longer exists):

```powershell
$flutter = 'C:/Users/Lenovo/Documents/Codex/2026-10-21/files-mentioned-by-the-user-aashraya/work/flutter-sdk/bin/flutter.bat'
& $flutter --no-version-check run -t lib/main_motion_lab.dart
```

Choose an attached device. For the local Flutter web preview:

```powershell
& $flutter --no-version-check run -d web-server --web-hostname 127.0.0.1 --web-port 5187 -t lib/main_motion_lab.dart
```

This compiles the native Flutter widget implementation to a preview; no HTML widgets, React, CSS, JS, or motion libraries are embedded in the app. Normal builds still use `main.dart`.

Hold the first pill, drag away to cancel, compare loading/disabled states. Open either capsule and reverse with Collapse or an outside tap. Drag the selector from the selection's current position. Use Tab, Enter/Space and Escape. Test all eight palettes, both appearances and the three language previews. Reset icons dispose and recreate the corresponding demo only.

## Design review

Read the actual local apple-design, animate, emil-design-eng and animation-performance skills, including the press/popover recipes. Motion here serves feedback, state indication, and continuity. The lab is deliberately a place for occasional comparison; production high-frequency controls warrant substantially less motion.

This review is based on source inspection of Home (including its all-stories dialog), Search, Story Detail, Story Reader, Comic Reader, Profile, Settings, theme picker, reading-style selector, floating navigation, and glass primitives. It is not a new runtime visual audit of every production screen.

| Before / existing behavior | After / lab experiment or recommendation | Why |
| --- | --- | --- |
| Eight authored light/dark palettes in `app_theme.dart`, warm Signature and lifted dark surfaces | Keep those palettes; preview via `AppTheme.forLocale` | Balnadu already has an appropriate identity, not a generic iOS skin |
| `GlassSurface` differentiates zero-blur content from blurred chrome; atmosphere confines decorative washes to the page | Reuse the atmosphere and inherited theme roles; only lighting demo opts into constant bounded 6σ blur | Preserve clear reading hierarchy and avoid stacked backdrop filters |
| Floating navigation already has drag tracking, spring physics, and reduced-motion handling | Preserve it | Replacing a sophisticated interaction adds risk without a clear benefit |
| Home continuation/spotlight/landscape cards have purposeful hierarchy; all-stories dialog already uses a 200ms reduced-motion-aware transition | Preserve layout and dialog motion; consider only small press feedback | Children should recognize the story before noticing animation |
| Search has a clear glass field and discovery filters | Prototype selection movement only on a small mutually exclusive filter group | Helps track state; adding motion to keystrokes would impede search |
| Detail reading actions already show resume state and progress | Separate capsule experiment with sample progress, no actual reader connection | Evaluate discoverability before hiding two useful reading actions |
| Profile presents learning progress and achievements, rather than a generic tabbed page | Keep existing hierarchy; do not invent tabs to justify a selector | Celebrate achievement without constantly moving content |
| Settings has clear segmented setting rows and an existing theme picker | Consider a calm moving selection surface within those existing rows | State movement earns its place more readily than decorative bounce |
| Reader curl, manuscript flow, approved compact wheel, comic magnifier and reader style selection | Preserve all implementations and positions | Reading stability and stakeholder approval take precedence |

## Components and configuration

- `LabSpring`: unbounded, local controller; `retarget` accepts a Flutter `SpringDescription`, reduced motion, and optional release velocity. Captures live value and velocity before replacing a simulation. `finish` resolves an in-flight target when accessibility changes. Dispose with the owning State.
- `LabGlass`: inherited theme colors, radius, light amount, optional blur, and active accent wash. Dense translucent fills preserve text readability; high contrast selects opaque fills and skips blur. Shadows sit outside the clip. Does not mutate `AppColors.palette`.
- `SpringGlassButton`: label, icon, nullable action, loading, opt-in haptics, opt-in lighting. Immediate pointer-down response; native InkWell handles activation, gesture arbitration, keyboard, focus, and cancellation. Loading is a static hourglass (no perpetual reduced-motion spinner).
- `ExpandingReadingPill`: compact/story/comic labels, resume presentation, and sample action callback. One shared book icon survives the morph. Full-sized content is clipped rather than squeezed/reflowed each frame. Outside tap and Escape collapse it; focus transfers to Close, then returns to the trigger. Hidden actions are excluded from focus and semantics.
- `MagneticSelector`: three localized labels and selection callback. Native text buttons offer keyboard focus and selected semantics. A horizontal drag tracks relative delta without centering under a new touch; release projects 80ms forward, chooses the nearest segment, and passes normalized velocity (bounded ±6 segments/s) into the settle simulation. Cancellation returns to the committed selection. At large text sizes on narrow screens the same three choices stack vertically; taps and keyboard remain available, while drag is disabled so the page can scroll naturally.

All action touch targets are at least 48 logical pixels high. Native button focus indications remain available. Text wraps with user scaling; expanded surfaces grow with the text scale. English, Kannada and Hindi action labels are local lab copy, not changes to translations or story content. Lab explanatory text and sample Bahubali progress remain English.

## Animation specifications

Physical springs have no fixed duration. Listed settling characteristics describe intent, not measured device latency or FPS. The source defines the precise parameters; mass is 1 throughout, damping coefficient is `2 × ratio × sqrt(stiffness × mass)`.

| Interaction | Stiffness | Damping ratio / coefficient | Properties and intent |
| --- | --- | --- | --- |
| Press | 900 | 1.0 / 60 | Compression starts at pointer-down, approaches 0.97 scale quickly; no press overshoot |
| Release | 500 | 0.78 / 34.88 | Return to scale 1 with restrained overshoot; existing velocity retained |
| Expanding capsules | 320 | 0.9 / 32.20 | Width and height share one spring; radius 30→24; same geometry on collapse |
| Selection | 500 | 1.0 / 44.72 | Critically damped translation, no gratuitous bounce during rapid switching |

Tolerance is .001 units for displacement and velocity. Capsule geometry and opacity are clamped to valid bounds, preventing overshoot from producing invalid sizes or content leakage. Press scale uses the unbounded simulation to retain a small release overshoot. Content opacity reveals over the latter 65% of expansion, while compact text fades in the first third. The shared icon interpolates vertically into the expanded header. Border highlight and a small material wash follow the lighting button's press value. Blur and shadow radius never animate.

The capsules reserve a fixed maximum footprint inside each demo. Only the small surface changes layout each frame, so siblings do not move; text lays out at final width. This is a deliberate Flutter-specific tradeoff for genuine shape morphing rather than distorting text with a surface-wide scale. Controllers and rebuilds remain local; section boundaries isolate repaint work. These choices require device profiling before production adoption.

Reduce motion combines the lab toggle with system `MediaQuery.disableAnimations` using OR: the lab cannot override a device accessibility request. Geometry resolves immediately; press scale is removed, while material state still communicates feedback. Existing in-flight simulations finish when the setting changes. Keyboard opening and selection are immediate. Disposal stops tickers through controller disposal; no delayed animation futures mutate widget state.

## Production recommendations — approval required before implementation

| Screen | Existing control | Proposed interaction | Benefit | Priority | Risk |
| --- | --- | --- | --- | --- | --- |
| Settings | Light/Dark/System segmented row | Critically damped selection surface, instantaneous keyboard path | Clarifies the active preference | P1 | Low–medium: adapt existing row constraints and system-state updates |
| Search | Mutually exclusive discovery filters | Short, calm indicator travel within an existing group | Makes selection easier to follow | P1 | Medium: preserve filter logic and localization widths; avoid for independent multi-select chips |
| Story Detail | Read Story / Read Comic actions | 3% press feedback and subtle rim response on existing visible actions | Immediate tactile confirmation | P1 | Low–medium: retain existing resume/progress presentation and action handlers |
| Theme selection | Existing palette choices | Quiet press response, retain current selected marker | Confirms deliberate selection without competing with palette change | P2 | Low: avoid animating an entire palette swap |
| Home / All Stories | Story/category activation | Very subtle press feedback on a small number of launch controls | Clear affordance for children | P2 | Medium: gestures must preserve shelf scrolling and cancel correctly |
| Home continuation | Existing resume card | Consider expanded capsule only after a discoverability comparison | Compact optional contextual progress | P3 | High: currently visible story identity/progress should not become harder to find |
| Story Detail | Two reading actions | Morphing choice capsule as an optional future experiment | Space saving on constrained layouts | P3 | High: adds a tap and hides two choices; prefer existing visible actions unless usability testing supports it |
| Profile | Journey sections, achievements, profile controls | Retain hierarchy; subtle press only on existing profile-switch trigger | Predictability and accessibility | Defer | No established Stories/Comics/Favorites tab group to replace |
| Readers / floating controls | Approved wheel, magnifier, curl, vertical flow, navigation cluster | No change | Protect concentration, learned gestures and approved behavior | Preserve | High regression risk; no demonstrated unmet need |

Reject ambient looping bounce, animated search typing, bouncing story text, glow enlargement, automatic capsule expansion, and applying a spring to every button. Haptics remain opt-in and were not validated on a physical device.

## Evidence and validation

See `.codex-review/motion_lab/index.html` for both appearances of all five demos, with actual host Flutter frames driven by test pointer events. `lab_header.png` and `lab_scroll_*.png` show the integrated lab. Individual rest, pressed and active PNGs accompany the animations. GIF playback uses sampled 33ms test-clock steps; it is not a performance trace or Android recording.

Reproduce captures and package them:

```powershell
& $flutter --no-version-check test tool/motion_lab_review_test.dart
python tool/package_motion_lab.py
```

Focused tests cover press/cancel/release, rapid taps, disabled/loading blocking, expansion reversal, action invocation, outside dismissal, Escape with focus restoration, drag release/cancel, disposal mid-motion, spring continuity, and all eight palettes × two appearances × two Indic label sets at 2× text scale. Missed test taps are fatal. The capture harness loads real existing Nunito/Lora/Indic/Material fonts from the project's review font cache; no substitute mockup is used.

Full repository test run: **928 passed, 333 skipped**, no failures (8m59s). The skipped tests are reported by the existing suite; they are not counted as validation. Focused interaction run: **6 passed**. Flutter-rendered demo capture run: **1 passed**; localized capture: **1 passed**. `git diff --check` passed. Final full `flutter analyze`: **no issues found**. After the narrow-screen adaptation, both large-text tests passed again. Full logs are retained alongside the gallery. No dependencies or production files changed.

No Android target was attached (`flutter devices`: Windows, Chrome, Edge). Device haptics, TalkBack, Android font fallback and GPU frame performance therefore still need real-device validation. No 60/120 FPS claim is made. A second-pass review on a mid-range Android device should profile both UI and raster timings while repeatedly reversing capsules and scrolling past the constant blur demo.
