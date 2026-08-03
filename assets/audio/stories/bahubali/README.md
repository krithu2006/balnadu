Drop the 51 Bahubali narration files directly in this folder.

## Filenames (exact) — 17 scenes × 3 languages
```
scene_1_en.mp3  →  scene_17_en.mp3    (English)
scene_1_hi.mp3  →  scene_17_hi.mp3    (हिंदी)
scene_1_kn.mp3  →  scene_17_kn.mp3    (ಕನ್ನಡ)
```

The reader picks the file matching the language currently selected, so all
three sets are needed for a scene to be fully narrated.

## One code change when these land
`lib/data/sample_stories.dart` has:

```dart
const bool narrationAssetsAvailable = false;
```

Flip it to `true`. Until then every page reports "no audio", so the reader's
audio button shows its unavailable state and explains itself on tap rather
than looking playable and doing nothing. The paths themselves are already
final — that flag is the only line that needs to change.

If only *some* scenes are recorded, keep the flag `false` until the set is
complete, or the unrecorded scenes will show a play button that silently
fails.

## Narration tone, per chapter
| Chapter | Scenes | Tone |
|---|---|---|
| 1 — The Kingdom Divided | 1–3 | calm storyteller |
| 2 — Two Brothers, One Choice | 4–5 | building tension |
| 3 — The Three Peaceful Contests | 6–8 | energetic |
| 4 — The Change of Heart | 9–10 | slow and gentle (most important) |
| 5 — The Path to Peace | 11–13 | peaceful |
| 6 — The Giant of Shravanabelagola | 14–17 | warm and wondering |

## Format
`.mp3`, mono is fine for narration. Keep each file small — these bundle into
the app binary, and 51 of them adds up.

The scene text being read is in `lib/services/language_service.dart` under the
`bahubali_scene1` … `bahubali_scene17` keys, in each language block.
