# Phase 10B.4 — Jina Trails

Phase base: `552c74cdb6e47dd123e1e11e7297087a91a255d5`. Review builds use `BALNADU_ADVENTURE_REVIEW=true` and `BALNADU_PHASE_09C_QUIZ_REVIEW=true`.

## Implementation

- Jina Trails and the seven destination names appear in English, Kannada, and Hindi. Stable place IDs continue to drive the original destinations.
- The approved world WebPs place Memory Garden at the central lotus pond and Ahimsa Garden in the lower-right deer meadow. That mapping was kept because the artwork has no separate Memory Garden pavilion. The Memory Garden game still opens on its own pavilion screen.
- Each artwork has its own coordinates for names, tap regions, water, and the butterfly path. A frame change updates the visible art and coordinates together. The fixed Home controls remain over the scrollable composition, and each destination has one accessible action. The map/list switch retains keyboard focus.
- Map ambience pauses on backgrounding, route coverage, and departure from Play. Reduced motion and the large-text list remain available. Butterfly path preview uses the existing review flag and has no progress or profile writes.
- Play allows landscape rotation on mobile. Returning to Read or leaving the Home Play view restores the original portrait policy. The iOS orientation declaration permits this opt-in, but iOS device execution requires separate verification.
- Settings, Family Dashboard, and Personalization share sampled glass. The original bottom navigation implementation and golden, world artwork, story quiz logic, and Memory Garden gameplay files retain their prior behavior.

## Android layout diagnostic

The previous report included a secondary `RenderFractionalTranslation` / `hasSize` message. Inspect the first exception and its full stack before the secondary assertion. The current notification entrance uses a bounded `SlideTransition` inside its positioned overlay, and Home replaces tab contents on selection. The host test covers 60, 140, and 350 ms tab changes and starts switching 45 ms into a notification slide.

A physical Android reproduction still requires the affected build commit/flags, Android model and API level, display size and density, font scale, orientation, system insets, keyboard and banner state, and the exact tab/route sequence. Capture unfiltered Flutter and logcat output from before that sequence through the first layout failure. No exception suppression was added.

## Verification and review evidence

- Independent Elephant–Goldfish design and code reviews were saved with the review evidence. Their findings led to paired artwork and hit regions at clock boundaries, stable keyboard focus across map/list views, a visible guide entry point in short viewports, cancellation during an interrupted camera entry, and more space for the Kannada labels.
- Flutter widget captures cover day and night, all three languages, small and standard phones, tablet, portrait, landscape, map/list, landmarks, and the fixed header underlap. The Settings, Personalization, and Family Dashboard captures use the same glass implementation. Widget frame recordings show the waterfall, stream, lotus ripples, and review butterfly.
- The host offline exercise blocked network creation and verified bundled readers, local restart, and profile isolation. The Adventure tests cover Memory Garden profile ownership, quiet hours, and limits. The quiz checks cover the five neutral selections, final results, and ordered review.
- The API 37 Android emulator opened the review APK in airplane mode, rotated Play to landscape, entered both the temple preview and Memory Garden, and exercised rapid Home, Profile, and Search tab changes. See the Android recording and scoped logcat alongside the Flutter evidence. A physical-device run remains outstanding.
- The review APK contains byte-identical copies of the six packaged world WebPs. The source of the original bottom navigation, its test and golden, and the Memory Garden round logic match the phase base.
- Final static analysis found no issues. The complete default run recorded 1,834 passes, 356 skips, and one assertion for the retired Personalization label. Updating that assertion to the approved label required no production change. The complete 11-test Personalization file then passed.
- The final visual and navigation suite passed all 13 checks, the shared underlap suite passed 18, and the targeted portrait-tablet capture passed. The broader review-flag sweep passed 54 checks. Its only failing assertion was a vertical-coordinate comparison on the scrolling map/list toggle. The corrected check for stable placement across views and retained focus passed in the final visual suite.
- The Android emulator log contains no matching Flutter layout exception during the tested sequence. Physical Android and iOS hardware verification remain outstanding.
