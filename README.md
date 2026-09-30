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

## Regenerating brand icons

The launcher, splash, About identity, and web icons use the unchanged
`assets/logo/app_logo.png`. The transparent `app_logo_adaptive.png` remains in
the share card; `name.png` remains the wordmark.

```bash
flutter pub get
dart run flutter_launcher_icons
dart run flutter_native_splash:create
python3 tool/finish_brand_icons.py
```

The last step requires Pillow, adds padding to web maskable icons, syncs the
public favicon/icons in `client/`, and writes `build/branding/icon-review.png`.
Run it after every launcher regeneration: the upstream generator emits identical
regular and maskable web icons. Android uses a 16% foreground inset on a deep
blue background; the review sheet approximates common launcher masks. Check the
installed APK on a phone as launcher rendering can vary.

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
```

## Adding content or assets

Comic text and its English, Hindi, and Kannada translations live in:

- `lib/data/bahubali_comic_text.dart`
- `lib/data/bahubali_comic_translations.dart`

Keep the same localization keys in all three languages. Comic page paths must match the
filenames in `lib/data/sample_comic.dart`. When adding an asset directory, register that
directory in the `assets:` section of `pubspec.yaml`; Flutter asset folders are not
recursive by default.
