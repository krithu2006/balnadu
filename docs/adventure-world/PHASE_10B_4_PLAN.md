# Jina Trails Implementation Plan

Use Superpowers' writing-plans workflow and implement in the existing feature/adventure-world checkout. The Phase 10B.4 brief governs scope.

## Design

The illustration is the main view. Use BALNADU's bundled Lora in English and its locale-specific display fonts in Kannada and Hindi, all at medium weight. Use ivory #FFFBEA by day, golden ivory #FFE7A6 at night, contour ink #231B13, gold #CC9E49 for the short ornament, and lantern amber #FFC05B for localized light.

```text
[ golden wordmark    Read / Play    menu ]   fixed on Home
[ Jina Trails                  guide list ]   scrolls with scenery
[ temple       flowing water      library ]
[ banyan     pond / Memory Garden    maze ]
[ palace                        Ahimsa meadow ]
[            original navigation        ]   fixed on Home
```

Use lettering above or below the illustrated silhouette, with extra width for Kannada and Hindi. Drop the old point counter and map plaques so the watercourse and path remain visible. The seven stable place IDs still drive routes. Memory Garden corresponds to the central lotus pond in all four current WebPs. Ahimsa Garden corresponds to the deer meadow in the lower right.

## Implementation Plan

- [x] Derive normalized hit rectangles and label anchors from each original WebP. Add one keyboard, pointer, and accessibility target per destination. Verify no hit rectangles intersect and tap the art directly in all variants. Preserve the list fallback for large text.
- [x] Rename the visible world, destination text, navigation copy, and settings text in English, Kannada, and Hindi. Reuse the games and account gates.
- [x] Add bounded waterfall, river and pond motion keyed to the art. Add restrained foliage, lanterns, fireflies, and butterflies. Trace a separate review-only butterfly route over the winding path, with no saved state. Test pause on a covered route, background, and reduced motion.
- [x] Check fixed Home, Settings, Family Dashboard, Personalization, and shared floating header callers. Use the existing sampled glass lenses. Preserve Home's Read art and bottom navigation source and golden.
- [x] Exercise the existing rapid-tab and notification reproducer, quiz and Memory Garden flows, offline and profile handling. Record the remaining device diagnostic if ADB has no device.
- [x] Capture the Flutter layouts and interaction frames. Run analysis and the full regression once stable. Create the debug APK, checksum, inventory, results, progress, and ZIP in the review directory. Commit and push only the requested branch after verification.

## Design decisions after independent review

Each artwork owns its coordinates. One aspect-ratio box fits the image, labels, hit regions, painted effects, and pathway. One transform moves them together for the Memory Garden entry. An orientation-only layout would be shorter to maintain, but the waterfalls and riverbanks differ between daylight and moonlight. The seven illustrated footprints have clear separation, so individual bounding rectangles provide full object coverage and generous touch areas with no overlap. Contours would become worthwhile if later art places interactive objects closer together.

The world uses one tap and focus target for each illustrated destination. Lettering and effects have no pointer or semantic actions. Large text and accessible navigation use the named destination list. The map/list control stays in place during manual switching. Memory Garden's map entry stays at the lotus pond and Ahimsa Garden stays at the deer meadow. The separate Memory Garden game still opens at its pavilion.

Live glass reuses the existing clipped backdrop filters and soft contrast behind foreground ink. A separate full-width blur layer would hide content between controls and break the visual continuity with Home.
