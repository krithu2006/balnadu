# Draggable Home/Profile navigation

## Scope and files

- `lib/widgets/glass_nav_cluster.dart`: direct horizontal manipulation, release physics, gesture cancellation, responsive geometry, and continuous icon/label styling.
- `lib/screens/home_screen.dart`: PageStorage keys around the existing Home/Profile tab children to retain their scroll offsets. No screen content or routing controller changes.
- `test/glass_nav_drag_test.dart`: 23 focused gesture and page-state tests.
- `test/visual_polish_review_test.dart`: held-drag captures at progress 0.15, 0.35, 0.50 and 0.72 in light/dark modes.
- This report.

Existing uncommitted liquid-glass work in the theme, shared glass widget, navigation widget/tests, visual tests and previous report was retained. No additional theme, native, reader, authentication, or Search changes were made for this interaction task. Nothing was committed or pushed.

## Implementation found and changes

The existing `GlassNavCluster` used one animation controller to move a custom-painted glass lens between two tap targets. Search was a separate circle. The existing callback IDs are Home 0, Search 1 and Profile 2; these remain unchanged. HomeScreen selects the current tab through HomeController rather than pushing routes.

The same controller now holds actual normalized position: 0 is Home and 1 is Profile. LayoutBuilder measures the track and uses half its width as travel distance. During a held drag, pointer displacement is applied immediately to the initial lens position, clamped to the track. There is no tween between drag updates. Preserving the initial pointer offset avoids jumping when dragging from an icon, label or background. Global pointer coordinates and a refreshed anchor preserve progress when the track resizes.

Horizontal gesture slop is 8 logical pixels. Release selects Profile at progress >= 0.5, otherwise Home. A directional flick of at least 650 logical pixels/second overrides the midpoint if net movement is at least 10 logical pixels. Cancel returns to the destination at drag start, correcting the live page if needed. Reversals and interrupted settling animations use the current position.

Release uses SpringSimulation with mass 1, stiffness 600 and damping 49 (approximately critical damping). Pointer velocity contributes to the initial spring velocity; exact endpoints are assigned on completion. Drag/release deformation is limited to about 6% horizontal stretch and 1.4% vertical compression. Existing tap animation and glass material are retained. Reduced motion still follows the pointer, removes deformation and snaps on release.

Icons and labels interpolate with progress. Live page selection uses hysteresis: Home changes to Profile at progress >= 0.55; Profile changes to Home at progress < 0.45. Inside the band, the last live destination is retained. Only stable threshold crossings emit selection callbacks. Local bookkeeping deduplicates events even before the parent has rebuilt. Parent acknowledgement does not interrupt the held gesture or animate the lens away from the finger. Release keeps the original midpoint/velocity spring behavior and emits a correction only if its final destination differs from the last live destination. Repeated taps still reach the existing controller behavior.

The final live-switch polish changed only `lib/widgets/glass_nav_cluster.dart`, `test/glass_nav_drag_test.dart`, the expected selection in `test/visual_polish_review_test.dart`, and this report. It uses existing immediate content switching without adding page transitions. Scroll keys and routing from the earlier implementation are unchanged. No haptics were added.

The project had no existing HapticFeedback use, so no haptics or platform dependency was introduced. Search retains its separate button, callback IDs, repeated-tap behavior and geometry; it is outside the drag range.

An integration test exposed existing scroll-offset loss when replacing tabs. PageStorage keys now preserve Home/Profile offsets without changing their existing mount/unmount lifecycle, controllers or navigation architecture. The test verifies Home at 180 and Profile at 120 logical pixels after switching back and forth.

## Verification

- Changed Dart files formatted with dart format.
- flutter analyze: no issues found.
- Full flutter test after live-switch polish: **674 passed, 76 skipped, 0 failed**.
- New focused gesture tests: **23 passed**.
- Existing navigation tests: **8 passed** (included in full suite).
- Opt-in light/dark visual captures: **2 passed**. Inspected held intermediate positions in both modes; captures are in `.codex-renders/drag-selector/`.
- git diff --check: passed.

Tests cover direct movement before release, tap coexistence, reverse/reverted drags, velocity in both directions, cancellation, tiny movement, repeated taps, settling interruption, reduced motion, Search isolation, callback counts, scroll retention, widths 320/360/390/430/900 and resizing during a held gesture.

Validation used Flutter widget tests and rendered captures. Physical-device touch feel has not been verified in this task.
