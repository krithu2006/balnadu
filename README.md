# Balnadu

Balnadu is a Flutter app that introduces children to Jain stories, values, and heritage
through illustrated prose, comic pages, quizzes, and a tap-a-word glossary. The app is
designed for children roughly 6–12 years old, while remaining useful for family reading.

The display name is **Balnadu**. The Dart package name remains `jain_stories_app`.

## Stories

The app currently contains two independent stories. Reading progress, comic progress,
quiz results, badges, and resume positions are tracked separately for each story.

| Story | Prose scenes | Chapters | Comic pages | Theme |
| --- | ---: | ---: | ---: | --- |
| **Bahubali — The Prince Who Conquered His Pride** | 13 | 5 | 14 | Rishabhadeva's renunciation, the two brothers, the peaceful contests, and Bahubali's change of heart |
| **Shravanabelagola — The Story of the Great Statue** | 4 | 2 | 10 | Chavundaraya, Kalaladevi, the statue's creation, and the Gullakayajji milk miracle |

The comic catalog contains 24 reader assets (`comic_page_0.jpeg` through
`comic_page_23.jpeg`). The first story uses the first 14 reader pages; the second story
uses the remaining 10, beginning with its title-card page.

## Features

- Illustrated Story Reader with animated page turns and chapter-complete checkpoints
- Comic Reader with three-panel page support and a single-panel title-card layout
- English, Hindi, and Kannada language switching throughout the reading experience
- Ten-question final quiz for each story with scoring, stars, and badge unlocks
- Three-question quiz after every chapter, with scores stored separately from final quizzes
- Search by story, virtue, character, festival, or free text
- Tap-a-word glossary with localized Jain terminology and definitions
- Local child profiles with independent progress and settings
- Double-tap Profile avatar or Profile navigation tab to switch quickly between profiles;
  the dedicated switch icon and avatar long-press open the full profile switcher
- Profile avatars, streaks, points, badges, reading history, and resume state
- Light and dark themes, including theme-aware Comic Reader controls
- Responsive layouts for phone, tablet, and desktop/web widths
- Parent Zone protected by a device-level PIN, with family progress and reading controls
- Optional narration controls and native shareable achievement cards
- Graceful image/audio fallbacks when optional assets are unavailable

All child data is stored locally with `SharedPreferences`. There is no cloud login,
backend, or account synchronization.

## Tech stack

- **Flutter / Dart** — UI and application logic
- **GetX** — state management, navigation, dependency injection, and localization
- **SharedPreferences** — local profiles, progress, settings, and Parent Zone data
- **google_fonts** — localized typography for English, Hindi, and Kannada
- **audioplayers** — optional story narration playback
- **share_plus / path_provider** — achievement-card rendering and sharing
- **image_picker** — custom local profile avatars
- **url_launcher** — the Settings feedback link

## Project structure

```text
lib/
  data/       Story, comic, quiz, glossary, badge, and search data
  models/     Story, comic, quiz, progress, and profile models
  screens/    Home, Story Reader, Comic Reader, quiz, Profile, Search, and Parent Zone
  services/   Progress, profiles, language, theme, settings, audio, glossary, and sharing
  widgets/    Reusable cards, controls, page turns, overlays, and responsive layouts
  theme/      Light/dark palettes and localized app theme configuration

assets/
  images/comics/bahubali/   Full comic-page artwork
  images/stories/bahubali/  Optional prose-scene artwork
  audio/stories/bahubali/   Optional narration files

test/                       Flutter widget and service tests
```

## Requirements

- Flutter SDK compatible with the Dart constraint in `pubspec.yaml` (`^3.12.2`)
- Android Studio/Xcode for mobile builds, or a configured Flutter desktop/web target

## Run locally

Install dependencies and launch the default device:

```bash
flutter pub get
flutter run
```

Useful verification commands:

```bash
flutter analyze --no-pub
flutter test --no-pub
flutter run -d chrome
```

For a release Android build:

```bash
flutter build apk --release
```

## Deploy from GitHub to Zoho Catalyst

This repository includes a Catalyst project configuration in `catalyst.json`. Catalyst
expects a web client in the `client/` directory, with `client-package.json` at that
directory's root.

Generate the deployable Flutter web client with:

```powershell
powershell -ExecutionPolicy Bypass -File .\tool\build_catalyst_client.ps1
```

The script runs `flutter build web --release`, copies the output into `client/`, and
creates `client/client-package.json`. Commit the generated `client/` directory along with
the source, then connect the GitHub repository in Zoho Catalyst's GitHub Integration and
deploy the default branch. Catalyst requires `catalyst.json` and the standard `client/`
project structure for repository deployments.

After changing the app, run the script again, increment the version in
`client/client-package.json`, and commit the regenerated `client/` directory. The generated
Flutter build is intentionally kept separate from `build/`, which remains ignored by Git.

If GitHub Integration is unavailable in your Catalyst account, use Catalyst Pipelines or
upload the generated `client/` package through Web Client Hosting instead.

Typical first-time GitHub setup:

```bash
git init
git add .
git commit -m "Prepare Balnadu for Catalyst"
git branch -M main
git remote add origin YOUR_GITHUB_REPOSITORY_URL
git push -u origin main
```

In Catalyst, choose **DevOps → GitHub Integration**, authorize GitHub, select the
repository's `main` branch, and deploy it. The repository must include `catalyst.json`
and the generated `client/` directory; screenshots, build caches, and Catalyst CLI
metadata are ignored.

## Adding assets

Comic pages are loaded from `assets/images/comics/bahubali/` and use the exact
`.jpeg` filenames referenced by `lib/data/sample_comic.dart`. The comic reader expects
portrait pages with three stacked panels, except for the title-card page.

Prose illustrations belong in `assets/images/stories/bahubali/` using the scene filenames
documented in that folder's README. Narration files belong in
`assets/audio/stories/bahubali/`; the app safely falls back when an optional file is
missing.

When adding a new asset folder, also register it in the `assets:` section of
`pubspec.yaml`, then run `flutter pub get`.

## Localization

Translations are defined in `lib/services/language_service.dart`. Comic-specific English,
Hindi, and Kannada text is kept in `lib/data/bahubali_comic_text.dart` and
`lib/data/bahubali_comic_translations.dart`. Preserve the same keys in all three locales
when adding or editing localized UI text.

## Notes

- `assets/images/comics/bahubali/` currently contains the supplied comic artwork.
- Prose illustrations and narration are optional and use visual/audio fallbacks until
  their files are supplied.
- The app is private and is not configured for publishing to pub.dev.
