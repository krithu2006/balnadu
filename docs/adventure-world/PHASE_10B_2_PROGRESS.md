# Phase 10B.2
Base afefe00532ae34df9d4d1c013b4b527096ddd9f1. Local review only.
The four Heritage Hills regions use a Moodbidri basadi study. Owner approval pending. Source https://karnatakatourism.org/en/attractions/thousand-piller-jain-basadi-moodbidre/
Future ideas only include the 24 Tirthankaras and Lanchhanas, karma, Karnataka temples, flag colours, Jain principles and virtues, and verified Jain knowledge and science learning.

## Local review
- Kept the fixed gold wordmark and reduced its lens tint. Extended the Play scenery behind controls, adjusted Heritage Hills targets and replaced only the fort regions in four WebPs. Landscape Memory faces and backs share dimensions. Existing flips and 440 ms shuffle retained.
- Five-question runs shuffle on entry and retry. Active sessions retain order and choices across rebuilds. Next and Submit defer feedback until results. Review uses original answer IDs, existing explanations or translated reader captions, and flags unavailable text. No new bank or activation.
- Flutter analysis clean. Focused default run passed 86 with four skipped. Adventure review run passed 28. After the sky and results adjustments, 26 focused review checks passed, including decoded captures. Both focused default checks also passed after adding banner motion and missing-caption checks. Runs overlap. Full regression pending.
- Android issue around 3:03 remains open. Home replaces tab contents directly. At 390 x 860, 60/140/350 ms Home → Profile → Search → Home transitions, including leaving Home 45 ms into a notification slide, did not reproduce RenderFractionalTranslation. No exception suppression. ADB listed no attached device. Need the first layout exception and stack before hasSize on the affected build, with display size, text scale, insets, keyboard/banner state and exact route sequence.
- Local checkpoint under ~/.balnadu-review/phase10b2 with phase10b2.patch, prompt.txt and screens. Apply patch to the clean base with git apply --binary. Run flutter test test/adventure/phase10b2_test.dart and repeat with --dart-define=BALNADU_ADVENTURE_REVIEW=true --dart-define=BALNADU_PHASE_09C_QUIZ_REVIEW=true. No release.
