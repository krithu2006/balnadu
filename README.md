# Balnadu

Balnadu is a Flutter app that introduces children to Jain stories, values, and heritage
through illustrated story pages, comics, quizzes, and a localized glossary. It is designed
for independent reading and family reading on mobile and web.

The app display name is **Balnadu**. The Dart package and Android application ID remain
`jain_stories_app`.

## Stories

The two stories are independent. Each story has its own prose, comic pages, chapters,
resume position, progress, quiz scores, badges, and reading time.

| Story | Prose scenes | Chapters | Comic pages |
| --- | ---: | ---: | ---: |
| **Bahubali** — *The Prince Who Conquered His Pride* | 13 | 5 | 14 |
| **Shravanabelagola** — *The Story of the Great Statue* | 4 | 2 | 10 |

Bahubali follows Rishabhadeva, the two brothers, their peaceful contests, and Bahubali's
change of heart. Shravanabelagola follows Chavundaraya, Kalaladevi, the creation of the
Gomateshwara statue, and the Gullakayajji milk miracle.

## Features

- Illustrated Story Reader with chapter checkpoints and animated page turns
- Comic Reader with three-panel pages and a title-card layout
- English, Hindi, and Kannada language switching
- Three-question chapter quizzes and a ten-question final quiz for each story
- Scores, stars, badges, streaks, points, glossary progress, and resume tracking
- Local child profiles with independent progress and settings
- Profile avatar selection, including gallery photos
- Search across stories, virtues, characters, locations, and festivals
- Light and dark themes with responsive phone, tablet, and desktop layouts
- Parent Zone protected by one device-level PIN
- Optional narration and native shareable quiz-result cards

All child/profile data is stored locally with `SharedPreferences`. The project does not
include cloud login, backend synchronization, or user accounts.

## Requirements

- Flutter SDK with Dart `^3.12.2` (see `pubspec.yaml`)
- Android Studio and an Android device/emulator for Android builds
- Xcode for iOS builds
- A configured Flutter web target for browser deployment

## Run locally

```bash
flutter pub get
flutter run
```

Useful checks and builds:

```bash
flutter analyze --no-pub
flutter test --no-pub
flutter run -d chrome
flutter build apk --release
flutter build web --release
```

## Deploy the web build with GitHub and Zoho Catalyst

This repository includes `catalyst.json` and a helper script that prepares the Flutter web
build in Catalyst's `client/` directory.

1. Build the deployable client:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\tool\build_catalyst_client.ps1
   ```

2. Commit the generated `client/` folder, then push the project to GitHub:

   ```bash
   git add .
   git commit -m "Prepare Balnadu web build"
   git branch -M main
   git remote add origin YOUR_GITHUB_REPOSITORY_URL
   git push -u origin main
   ```

3. In Zoho Catalyst, open **DevOps → GitHub Integration**, authorize GitHub, select the
   repository and `main` branch, and deploy it as a web client.

Run the build script again after app changes and commit the regenerated `client/` folder.
Flutter's `build/` directory and local screenshots/caches are ignored by Git.

## Project layout

```text
lib/
  data/       Story, comic, quiz, glossary, badge, and search data
  models/     Story, comic, quiz, profile, and progress models
  screens/    Home, Story Reader, Comic Reader, quizzes, Profile, Search, Parent Zone
  services/   Progress, profiles, language, theme, audio, glossary, and sharing
  widgets/    Reusable cards, controls, overlays, and responsive layouts
  theme/      Light/dark palettes and app theme configuration

assets/
  images/comics/bahubali/   Comic page artwork (`comic_page_0.jpeg`–`comic_page_23.jpeg`)
  images/stories/bahubali/  Optional prose illustrations
  audio/stories/bahubali/   Optional narration files

tool/build_catalyst_client.ps1   Flutter web → Catalyst client build script
catalyst.json                    Catalyst client source configuration
```

## Adding content or assets

Comic text and its English, Hindi, and Kannada translations live in:

- `lib/data/bahubali_comic_text.dart`
- `lib/data/bahubali_comic_translations.dart`

Keep the same localization keys in all three languages. Comic page paths must match the
filenames in `lib/data/sample_comic.dart`. When adding an asset directory, register that
directory in the `assets:` section of `pubspec.yaml`; Flutter asset folders are not
recursive by default.
