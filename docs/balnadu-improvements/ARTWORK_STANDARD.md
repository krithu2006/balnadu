# BALNADU artwork standard

Use Bahubali Swami as the Story Detail reference. Keep the transparent header,
lotus-and-vine background, separate Storybook and Comic Book actions, and
floating navigation. Preserve stable story IDs and local asset paths.

## Artwork by display role

| Role | Frame and fitting |
| --- | --- |
| Story Detail | Responsive width up to the detail content cap and the height left above the reading actions. Match the frame to the artwork's native ratio. Bahubali retains its approved top-aligned crop. |
| Home Featured and Continue Your Journey | Use the existing wide card artwork behind the glass scrim. Review the foreground cover independently of the background banner. Tall or content-driven cards can crop a banner more than a nominal 16:9 preview. |
| Explore, All Stories and Search | Use a wide banner in the 1.7:1 tablet-grid frame. Keep the complete cover in compact square slots unless that use has an approved crop. Keep the same slot dimensions while loading or showing fallback art. |
| Favourites, Family Dashboard and Profile | Preserve the artwork inside the existing compact square or circular slot. Use a separately approved square variant when the native artwork reads poorly at thumbnail size. |
| Storybook | Use native dimensions for the illustration frame and preserve the prose layout. Reserve its space before decoding. |
| Comic Book | Preserve the complete page and all lettering. Keep the existing authored panel alignment. Quiz excerpts can show a designated panel using native page proportions. |

Use the current Flutter constraints and a screenshot from the real screen to
determine the target ratio before preparing a variant. Preserve proportions and
inspect the painted bounds. Use the surrounding design outside a contained image
and avoid opaque matte inside its frame.

## Adding or replacing artwork

1. Register the story using a stable ID and supply separate cover, hero and
   banner paths where the images serve distinct roles. Keep prose and comic page
   paths in their respective catalogues. Reuse a suitable existing asset when
   it serves more than one role. Register any new asset directories in
   `pubspec.yaml`.
2. Run `python -m pip install Pillow` if Pillow is unavailable. Run
   `python tool/validate_story_artwork.py --write` to refresh native dimensions,
   then run the same command without `--write` to check them. Use
   `--inventory <file.csv>` to record dimensions, aspect ratios, byte counts
   and SHA-256 hashes. Ordinary Flutter tests also compare the metadata to
   image headers and detect missing or stale entries.
3. Test the story in each role. Review focal points before using a crop. Inspect
   faces, poses, gestures, Tirthankara idols and hairstyles, Digambara
   Munivarya appearance, pinchi, kamandala, sacred symbols and Jain temple
   architecture. Keep the full composition when cropping would remove a detail
   essential to the scene.
4. If the real frame needs a new ratio and neither responsive presentation nor
   an existing asset looks right, extend only the surroundings of the approved
   original. Preserve the original subjects, actions, expressions, clothing,
   proportions, lighting, palette and historical setting. Save the reviewed
   derivative separately and keep the original master. Preserve historical
   photographs as authentic sources and comic pages as complete compositions.
5. Check exported dimensions and quality at phone and larger-screen sizes.
   Compare byte counts and use optimized formats appropriate to the source.
   Keep approved media bundled locally.
6. Run `flutter analyze` and the artwork test suite. At 320, 360, 390 and
   430 dp, on a taller phone and at tablet/desktop sizes, verify hero framing,
   card crops, both reading actions, and navigation clearance. Check Signature
   and Peacock in light and dark, Kannada, English and Hindi, and large text.
   At large text sizes, verify that both actions can be reached by scrolling.
   Inspect the actual painted image and source region after decoding.

Focused checks:

```text
flutter test test/artwork_fit_test.dart test/story_asset_integrity_test.dart test/discovery_artwork_fit_test.dart test/story_detail_title_layout_test.dart
flutter test --dart-define=BALNADU_REVIEW_ROOT=<output> --dart-define=BALNADU_REVIEW_PHASE=after tool/final_artwork_detail_capture_test.dart tool/discovery_artwork_review_test.dart
```

The optional capture run writes the viewport, decoded source size, visible
source crop, painted rectangle, action clearance and screenshots for review.
When artwork is pending, identify the missing asset by path in the existing
integrity test and track it with its content. A fallback is for incomplete
content and load failure.

Apply the [comic lettering standard](COMIC_LETTERING_STANDARD.md) to all new comic pages.
