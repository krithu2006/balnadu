# Balnadu visual polish review

Implemented on 3 October 2026. No commit or push was made.

## Design findings and implementation

The previous dark backgrounds approached black, and the shared glass renderer multiplied every dark fill's opacity by 0.75. This weakened separation between the background and cards and also diluted explicitly chosen overlay fills. Gold borders and additive shadows varied between language controls, story actions, Search and navigation. Stationary Profile, avatar and reader surfaces used unnecessary backdrop filters. Settings combined appearance and reading preferences in a large group. Auth always selected a dark palette even when the app used light mode.

The new system uses tinted dark backgrounds, a clearly raised card level and a denser floating-chrome level. Glass retains its authored opacity; sheen is broad and restrained, rims are quieter, and shadows provide depth without a colored halo. Scrolling cards use tint and borders; actual backdrop blur is reserved for floating chrome and transient overlays.

### Screens and components

| Area | Changes |
| --- | --- |
| Home | Frosted wordmark capsule, framed section icons, lighter dark ground and shared navigation; existing featured art and journey hierarchy retained. |
| Search / Discover | Quieter search-field and card borders, reduced chip glow, no blur on stationary filter chips, denser lower banner scrims beneath text. |
| All Stories | Stronger directional banner scrims on `StoryListCard`, consistent card material and less background interference behind descriptions. |
| Story Detail | Removed the stacked gold glow, softened outlines, normalized action and stats fills/elevation. Existing story/comic actions and hero art retained. |
| Story Reader | Removed backdrop filtering from the stationary reading sheet, reduced scene halo and illustration-frame shadow; shared back/language/title surfaces receive the revised material. |
| Comic Reader | Shared glass app-bar background, lighter tinted stage, much weaker artwork shadow and navigation halos. Comic artwork, captions, page frame geometry, zoom and turning remain unchanged. |
| Settings | Separate Appearance and Reading groups, frosted title capsule, larger section labels, icon tiles, adaptive segmented rows, quieter action rows, stronger active-switch fill. |
| About / Credits | Frosted title capsule, quieter identity-card outline, no redundant identity-card blur, clearer section hierarchy and shared contributor/support surfaces. Existing transparent logo and contributor art retained. |
| Profile | Header becomes two rows on narrow or enlarged-text layouts; stat cards stack without fixed heights for larger text; banner visibility and stat surfaces improved; no backdrop filters on stationary sections. |
| Family / Avatar | Shared palette and glass changes propagate throughout; family activity glow reduced; stationary avatar hero/card blur removed. No changes to progression, avatar selection or unlocking. |
| Auth | Welcome, create-account and login now follow the selected light/dark appearance. Larger logo in a frosted identity tile. Existing form and feedback components inherit refined inputs, colors and typography. |
| Dialogs / sheets | Password reset/change/success frames and sync-conflict dialog use actual frosted overlays. Theme picker uses the overlay recipe and previews each palette on a story/action surface. Other Material dialogs, sheets and menus receive consistent rounded borders, typography and restrained elevation. Badge and profile-switcher overlays inherit the updated glass system. |

## Palette and material tokens

All eight dark palettes have separately authored background, surface and elevated surface values. These are not a uniform white overlay.

| Theme | Previous background | New background | New surface | New elevated surface |
| --- | --- | --- | --- | --- |
| Signature | `#201915` | `#2B2521` | `#3A3029` | `#45392F` |
| Peacock | `#101E29` | `#203039` | `#2B3E48` | `#324954` |
| Forest | `#122017` | `#253128` | `#303E32` | `#394A3B` |
| Lotus | `#241720` | `#342731` | `#42333D` | `#4D3B46` |
| Mango | `#231B10` | `#302A20` | `#403527` | `#4C3E2C` |
| Ruby | `#211418` | `#30252B` | `#3F3038` | `#493942` |
| Amethyst | `#1A1728` | `#2B283B` | `#383248` | `#423B53` |
| Ocean | `#111B2A` | `#222E3E` | `#2E3C4F` | `#35465B` |

The new background relative luminance is about 1.84–2.47 times its prior value, depending on the theme. Dark foreground accents were adjusted to preserve contrast: Lotus `#FA91B4`, Ruby `#FF929F`, Amethyst `#C3A0FF`, Ocean `#8BBDFF`. Lotus now has a complementary jade secondary (`#29756B` light / `#78C4B4` dark); Ruby has copper (`#945B30` / `#E6AC72`). The other light base palettes retain their identities and benefit from the global material changes. Existing primary-button fills remain unchanged.

| Shared token | Before | After |
| --- | --- | --- |
| Card fill alpha, light / dark | `.54 / .78`, with additional dark reduction | `.78 / .88`, preserved exactly |
| Strong chrome fill alpha, light / dark | `.68 / .90`, with additional dark reduction | `.90 / .94`, preserved exactly |
| Card shadow alpha, light / dark | `.10 / .16` | `.055 / .10` |
| Floating shadow alpha, light / dark | `.16 / .25` | `.09 / .18` |
| Card shadow blur / vertical offset | `18/6` light, `12/4` dark | `12/3` both |
| Floating shadow blur / offset | `26/10` light, `18/6` dark | `22/6` both |
| Chrome / overlay blur | `22 / 18` | `16 / 20` |
| Bottom-nav blur | `28` | `20` |
| Bottom-nav fill alpha, light / dark | `.38 / .62`, with dark reduction | `.82 / .90` |
| Material card / primary-button elevation | `6 / 3` | `0 / 0` |

Light glass borders now use a 13% accent tint instead of a white-only outline. Dark rims use 13% white. Shared controls use 16–24dp radii, grouped Settings cards use 24dp, and overlay frames use 28dp. Custom reader geometry is retained.

## Shared implementation and responsiveness

`AppTheme` centralizes the palette, Material surface roles, outlined inputs, dialog/sheet/menu presentation, button sizes and elevation. `GlassSurface` and `glassDecoration` no longer dilute dark fills. `GlassTitlePill`, `GlassIconTile` and `GlassPageAtmosphere` provide reusable title, icon and page treatments. `GlassNavCluster`, `RoundGlassBackButton`, `LanguageToggleButton` and `PasswordDialogFrame` share the same hierarchy. Mounted back buttons and icon tiles explicitly depend on the inherited theme so their colors refresh immediately.

Settings segmented rows stack below 360dp available width or at increased text scale. Settings and About titles receive more width on narrow/enlarged layouts. Story Detail resume actions use minimum heights so tablet text scaling cannot clip the progress line. Profile utility controls move below the title on narrow/enlarged layouts. Profile stats use unconstrained full-width rows above 1.25x text scaling, fixing an overflow exposed by the 320dp Hindi render. Hindi body typography explicitly uses Noto Sans Devanagari rather than relying on Nunito's missing-script fallback; Kannada retains Noto Sans Kannada / Baloo Tamma 2. Translation keys and persistence are unchanged.

No authentication, cloud, backup, PIN, quiz, progression, narration, reader-engine, page-flip or vertical-flow business logic was modified. Theme choice and navigation callbacks remain the existing ones.

## Review images

All paths below are under the ignored directory:

`C:\Users\jaink\Program\balnadu\.codex-renders\polish`

- `index.html`: side-by-side gallery for all 11 requested areas in both appearances.
- `overview_light.png`, `overview_dark.png`: labeled overview contact sheets.
- `comparisons/<area>_<mode>.png`: full-size labeled Before / After pairs.
- `before/<area>_<mode>_before.png` and `after/<area>_<mode>_after.png`: individual renders.
- Areas: `home`, `stories`, `detail`, `story_reader`, `comic_reader`, `profile`, `settings`, `about`, `auth`, `dialog`, `theme_picker`.
- Modes: `light`, `dark`.
- `compact_hi`, `compact_kn`: supplementary 320×740dp, 1.5x-text Hindi/Kannada review renders.
- `tablet`: supplementary 800×1100dp, 1.5x-text English review renders.
- `palettes/theme_picker_light_after.png` and `palettes/theme_picker_dark_after.png`: all eight theme previews together.

These are actual Flutter widget review captures, not device screenshots or design mockups. Standard captures use 390×844 logical pixels rendered at 1.5x resolution. The harness loads actual font and image fixtures, allows large comic images to decode, and enables real shadow rendering. It uses fake authentication and seeded local progress; no account or cloud state is written. Review font fixtures use variable-family files, so exact platform font rasterization may differ.

The baseline is original commit `1c9b3c25c969e722bc3cd8ef2078526dbb0e05bb`, matching the clean working tree when the task began. `baseline/` contains an ignored source export for reproducible before captures, using a junction to the existing artwork. No Git worktree, branch or commit was created.

Run `./tool/visual_polish_review.ps1` from PowerShell to recreate After captures and compose comparisons. The script downloads missing review font fixtures only into the ignored folder; it does not alter app dependencies or assets. `-ComposeOnly` rebuilds the contact sheets and gallery from existing PNGs. `-Phase before` renders the checkout it is run against, so use the original source revision when regenerating a baseline.

## Validation

- `flutter analyze`: **no issues found**.
- Full `flutter test`: **611 passed, 32 skipped, 0 failed**. The skipped cases comprise the 22 opt-in visual captures and 10 pre-existing conditional tests.
- Review renders: **22 standard After cases, 22 compact Hindi cases, 22 compact Kannada cases, 22 enlarged-text tablet cases, and 2 full-palette gallery cases passed**. The original-revision Before suite also passed all 22 cases.
- All 16 theme/appearance combinations pass the existing semantic text/button contrast checks at **4.5:1 or greater**. The suite also exercises eight major screens across eight themes, two appearances and three languages.
- Existing tests cover auth/password flows, account sync, backup/restore, PIN flows, language controls, settings persistence, avatar/progression, quiz handoff, narration and both reader engines. These passed. Native audio plugin messages in the widget-test logs are test-environment diagnostics, not failing cases.
- Visual assertions were updated for intentional changes to logo size, glass opacity, neutral shadows, grouped-card radius and larger theme previews. Interaction and contrast expectations were retained. Dark foreground saturation is allowed to soften to preserve readability on the lighter surfaces; hue identity and distinctness checks remain.
- `git diff --check`: passed.

Logs: `analyze.log`, `full-tests.log`, `before.log`, `after.log`, `compact_hi.log`, `compact_kn.log`, `tablet.log`, and `palette-gallery.log` in the review directory. A final focused capture of Story Detail is in `detail-final.log`.

There are **44 standard Before/After PNGs**, **22 labeled comparison PNGs**, **2 overview sheets**, and **68 supplementary PNGs** for compact languages, tablet layout and the full palette gallery.

## Remaining art and device review

Existing story/comic art, thumbnails, avatar illustrations, logos and contributor portraits were preserved. A later art pass could standardize cover crops and illustration styles across stories; it is not needed for the shared UI changes. No new illustration assets were generated. Device GPU performance, actual system font fallback and native plugin dialogs still need a physical-device release check; widget review captures do not establish those properties.

## Changed files (29)

- `lib/screens/about_page.dart`
- `lib/screens/auth/auth_screen.dart`
- `lib/screens/comic_reader_screen.dart`
- `lib/screens/family_dashboard_screen.dart`
- `lib/screens/home_screen.dart`
- `lib/screens/my_avatar_screen.dart`
- `lib/screens/profile_tab.dart`
- `lib/screens/search_tab.dart`
- `lib/screens/settings_screen.dart`
- `lib/screens/story_detail_screen.dart`
- `lib/screens/story_reader_screen.dart`
- `lib/theme/app_theme.dart`
- `lib/widgets/auth/cloud_sync_conflict.dart`
- `lib/widgets/auth/password_dialog_components.dart`
- `lib/widgets/glass.dart`
- `lib/widgets/glass_nav_cluster.dart`
- `lib/widgets/language_toggle_button.dart`
- `lib/widgets/profile_sections.dart`
- `lib/widgets/story_list_card.dart`
- `lib/widgets/theme_picker.dart`
- `test/auth/auth_ui_test.dart`
- `test/color_theme_test.dart`
- `test/glass_nav_cluster_test.dart`
- `test/language_switcher_rollout_test.dart`
- `test/settings_theme_refresh_test.dart`
- `test/theme_picker_test.dart`
- `test/visual_polish_review_test.dart`
- `tool/visual_polish_review.ps1`
- `VISUAL_POLISH_REVIEW.md`

