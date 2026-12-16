# Phase 10B.3

Recovery commit `e21b19a` matches the Phase 10B.2 patch tree. Keep the existing Adventure review flag. No artwork, games or navigation changes.

- Light palettes only, including legacy profile and sync preferences. Settings previews use the eight existing palettes.
- Fixed compact header with a continuous Read / Play lens and separate page offsets. Local scenery updates at 06:00 and 18:00, on return, resume and Android/iOS clock signals.
- Reproduce captures with `flutter test --dart-define=BALNADU_ADVENTURE_REVIEW=true --dart-define=PHASE_09C_CAPTURE=true --dart-define=PHASE_09C_REVIEW_ROOT=.dart_tool/phase10b3/screens test/adventure/phase10b3_test.dart`.
- Physical Android RenderFractionalTranslation remains open. See PHASE_10B_2_PROGRESS.md for the missing first layout stack and device context.

## Verification
- Static analysis clean. Android debug Kotlin compiled offline. No physical device or iOS build verification.
- One default regression run during development had 1,763 passes, 352 skips and 69 failures. Fixed the header row structure and updated obsolete appearance and live-score expectations. All affected files passed targeted reruns (64, 109 and 27 tests, including related checks). No second complete run.
- Final gated Home, clock, slider and original navigation checks passed (13). Reviewed decoded phone and tablet frames and recorded real Flutter pointer drags in both directions. The clock dispatcher handles overlapping profile lifetimes. Bottom navigation source, golden and regression file are unchanged.
- Release still needs a clean final regression and native checks for clock events, drag feel and the previously reported Android layout error.
