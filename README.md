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

`assets/logo/app_logo.png` is the master artwork. The deterministic Dart tool
extracts and centers its circular emblem without redrawing the brand, then calls
`flutter_launcher_icons` and finishes the round/maskable assets:

```bash
flutter pub get
dart run tool/regenerate_brand_icons.dart
flutter analyze
flutter run
```

The generated launcher inputs live in `assets/logo/launcher/`. The standard icon
uses an opaque warm ivory background (`#FFF6E5`) and an 88% emblem diameter.
Android's transparent foreground places the emblem in a 64dp circle on the 108dp
layer, inside the 66dp safe circle. The configured additional inset is zero;
do not add padding a second time. Android round resources support older circular
launchers. iOS receives opaque square images and applies its own corner mask.
The same artwork is generated for Windows, macOS and web; web maskable icons use
a 76% emblem diameter and the checked-in `client/` public icons are synchronized.

The command verifies generated sizes, Apple/web catalogs, Android references,
foreground safe area and iOS opacity. It writes the actual generated icon preview
at `build/branding/icon-review.png`, showing four masks on three backgrounds.
Validate existing outputs with:

```bash
dart run tool/regenerate_brand_icons.dart --validate
flutter build apk --debug
```

On macOS with Xcode, use `flutter build ios --no-codesign` to validate the iOS build.
A launcher change requires rebuilding/reinstalling the app; hot reload does not
update native icons. If an installed launcher caches the old icon, first rebuild
and restart the launcher/device. Avoid uninstalling unless local progress is backed up.

The crop coordinates are authored for this specific artwork. If a future source
changes the composition, review the crop and preview before publishing. The source,
`app_logo_adaptive.png` used by existing UI, and splash configuration remain separate.
Do not regenerate splash assets merely to refresh launcher icons. The former
`tool/finish_brand_icons.py` entry point now forwards to the full Dart pipeline
and no longer requires Pillow.

Design reference: [Android adaptive icon safe areas](https://developer.android.com/develop/ui/compose/system/icon_design_adaptive).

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
  stories/<story_id>/       Cover, thumbnail, banner, and detail artwork
    story/                  Illustrated prose pages where available
    comic/                  Comic pages where available
  images/                  Shared About, avatar, and contributor artwork
  audio/stories/<story_id>/ Optional narration files
```

## Adding content or assets

Comic text and its English, Hindi, and Kannada translations live in:

- `lib/data/bahubali_comic_text.dart`
- `lib/data/bahubali_comic_translations.dart`

Keep the same localization keys in all three languages. Comic page paths must match the
filenames in `lib/data/sample_comic.dart`. When adding an asset directory, register that
directory in the `assets:` section of `pubspec.yaml`; Flutter asset folders are not
recursive by default.
