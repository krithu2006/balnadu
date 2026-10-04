# Liquid glass and bottom navigation polish

## Cause and scope

The starting tree was clean at `86c62d0`. Targeted history showed that `ef1acb0` replaced the earlier Home/Profile capsule plus separate Search button with one three-item dock. Its predecessor used a 38% light navigation tint; the current dock had risen to 76%, shared floating defaults were 80%, the upper sheen was 40%, and the selected pill blended onto an opaque card color. These stacked fills hid the backdrop despite the blur being present.

The supplied screenshots and sampled frames of `gemini_generated_video_ee163a61.mp4` were inspected before editing. The video informed the transparent inflated lens, stretching travel, curved rim and separate Search control. No old typography or unrelated screen layout was restored.

## Shared material

Only `GlassSurface` instances with nonzero backdrop blur receive the revised light material. Ordinary zero-blur cards retain their authored fills, sheen and shadows. Story banners/spotlight artwork are unchanged.

| Property | Before | After |
|---|---|---|
| Default light floating tint | 80% | 32% |
| Explicit light floating fills | Could reach 96% | Same hue, capped at 38% |
| Navigation light tint | 76% | 28% |
| Navigation dark tint | 86% | 62% |
| Light upper sheen | 40% | 16% |
| Nav blur | 20 | 20, independently clipped for each control |
| Shared chrome / overlay blur | 16 / 20 | Unchanged |
| Light floating shadow | 9%, blur 22, offset 6 | 5.5%, blur 12, offset 3 |

New semantic tokens are `glassFloatingFill`, `glassFloatingMaxAlpha` and `glassFloatingRim`. The light floating rim blends theme surface and specular colors; existing explicit borders remain honored. Dark shared material, rim, sheen and shadow are unchanged. Dark navigation becomes more translucent rather than darker/heavier.

## Navigation and animation

`GlassNavCluster` remains the single existing navigation widget with the same callback/index contract: Home **0**, Search **1**, Profile **2**. HomeScreen/controller state and routing were not modified.

- A shared Home/Profile capsule has equal hit regions and icon-over-label composition.
- Search is a separate 64-pixel circular glass control, 12 pixels away, with its own clipped BackdropFilter, tooltip and accessibility label. Search stays separate when active and gains a subtle inner lens; the left selector is hidden while Search is active.
- Height, SafeArea, bottom spacing and content-underlap padding are retained. HomeScreen already overlays the control on live scroll content; no opaque bottom bar was introduced.
- A 340 ms `AnimationController` and ease-in-out cubic interpolation move a single custom-painted lens. It stretches up to 24%, compresses vertically by up to 3 pixels and develops a shallow curved waist, then settles. Its transparent center, low-alpha accent tint, gradient rim and inset reflections approximate the reference without an opaque pill, extra blur layer, shader dependency, bounce or rotation.
- Interrupted transitions continue from the current position. Reduced-motion mode immediately moves to the destination with no stretching. Repeat taps still reach the existing callback, preserving quick-switch/focus behavior.
- Light labels use strong theme ink and a small local specular shadow to retain contrast over artwork without raising the opacity of the whole control.

## Files changed

- `lib/theme/app_theme.dart`: floating material tokens only; palette colors unchanged.
- `lib/widgets/glass.dart`: shared light floating-material treatment.
- `lib/widgets/glass_nav_cluster.dart`: two-control structure and animated lens.
- `test/glass_nav_cluster_test.dart`: structural, interaction, animation, reduced-motion, underlap and material tests.
- `test/visual_polish_review_test.dart`: opt-in artwork-backed lens captures.
- `docs/liquid_glass_navigation_report.md`: this report.

No Auth/Firebase, narration/TTS, settings layout/behavior, story data/assets, reader engine, quiz, avatar, progress, storage, native Android or content-order files were changed.

## Visual QA

Real Flutter widget captures are stored in `.codex-renders/liquid/` (ignored QA output). The six required Home/Profile/Search selected states were rendered and inspected in light and dark mode; the `stories_*` filenames are the Search/Discover tab. About, Settings and Comic captures were also checked for the shared material impact.

An additional fixture places the actual navigation over existing story artwork. Resting and 80/170/340 ms frames were rendered in both modes. The light captures visibly retain the dark sleeve and amber shrine colors through the blurred capsule and separate Search circle. Midpoint and settled lens shapes were inspected. This is a practical painted glass approximation, not optical refraction or a frame-exact reproduction of the generated reference video.

## Validation

- Changed Dart files formatted.
- Focused tests cover routing, selected semantics, Home/Profile grouping, separate Search, repeated taps, mid-flight stretch, containment, reduced motion, background underlap, light/dark translucency, and 320/360/390/430/900-pixel widths.
- Shared material tests confirm dense light floating fills are capped while zero-blur cards and dark fills remain unchanged.
- `flutter analyze`: passed, no issues.
- Final selected-state and lens capture run: 8 passed; the earlier shared-surface review added Settings/About/Comic light/dark captures.
- Full `flutter test`: **651 passed, 76 skipped, 0 failed** (727 total). Opt-in visual cases account for the two additional skips.
- `git diff --check`: passed.
- `flutter build apk --debug`: passed after the glass/navigation changes; output `build/app/outputs/flutter-apk/app-debug.apk`. Existing plugin Kotlin migration warnings did not block the build.

No commit was created and nothing was pushed.
