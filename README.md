# Thirtu Jain Stories

A Flutter mobile app that teaches Jainism to children (primarily ages 6–12, enjoyable for
all ages) through interactive illustrated stories. Client prototype for Akarsh.

Each story pairs a hand-built page-flip reader with a scored quiz, a tap-a-word glossary of
Jain terms, and translations across English, Hindi, and Kannada. A PIN-protected Parent Zone
gives parents a reading dashboard and controls (daily time limit, language lock).

## Tech stack

- **Flutter** / Dart — UI and app logic
- **GetX** (`get`) — state management, navigation, dependency injection, and localization
- **SharedPreferences** — local persistence (progress, settings, parent PIN — no backend)
- **google_fonts** — typography (Baloo 2, Nunito, Noto Sans Kannada, Baloo Tamma 2, Lora)
- **audioplayers** — narration playback (degrades to silence if the platform plugin is
  unavailable, so a missing codec never crashes the reader)
- **share_plus** / **path_provider** — rendering and sharing the achievement card via the
  OS share sheet

## Running it

```bash
flutter pub get
flutter run
```

Run the test suite with:

```bash
flutter test
```

## Feature status

**Built and working:**
- Home screen with daily moral quote and story card
- Story Reader — hand-built Transform-based page-flip (not the `page_flip` package, which
  doesn't re-render on a language toggle mid-story)
- Quiz + Results with scoring, stars, and badge unlocks
- Search tab — filter by virtue, character, or festival, plus text search
- Profile tab — avatar, level, stats, 8-badge grid, story history, streak tracking
- Settings — language (EN/HI/KN), text size, audio toggles
- Tap-a-word glossary — 12 Jain terms with popup definitions, translated in all 3 languages
- Shareable achievement card — renders to PNG and opens the native OS share sheet
- Parent Zone — PIN set/verify/reset flow, Family Dashboard (reading time, quiz score
  chart, story history, words learned, daily limit and language-lock controls)
- Full English/Hindi/Kannada translation throughout the app

**Placeholder, pending real assets:**
- **Story illustrations** — no image files are bundled yet. Every scene falls back to a
  gradient placeholder with a book icon (see `assets/images/stories/bahubali/README.md` for
  the exact filenames/sizes the app already expects — drop them in and no code changes are
  needed).
- **Narration audio** — the audio pipeline is wired up (`AudioPlayerService`, per-page audio
  paths, playback controls) but `assets/audio/` is currently empty. No audio files are
  bundled.
- Only one sample story is implemented: "Bahubali – The Story of Shravanabelagola" (5 scenes).

**Not started** (per the product vision, deferred): puzzles beyond the quiz, offline
story downloads, Marathi/Gujarati/Tamil/Telugu, AI-generated narration, personalized
recommendations, family mode beyond the current Parent Zone, AR features, community
contributions.
