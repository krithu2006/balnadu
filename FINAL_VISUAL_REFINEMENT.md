# Balnadu final visual refinement

Baseline: `ef1acb0` — the completed previous polish pass, captured before any application edits in this task. No commits or pushes were made.

Open the review gallery at `.codex-renders/refinement/index.html`. It contains paired light/dark screens, enlarged dock/badge/reader-control comparisons, the eight-palette sheets, and the responsive samples. These are actual Flutter widget renders with bundled font fixtures, not Android screenshots.

1. **Visual problems fixed.** Search no longer floats separately from navigation. Supporting accents break up the repeated gold treatment. Floating glass has a clearer sheen and translucency. Auth and page backgrounds have restrained color atmosphere. Theme cards are shorter, and discovery-card text reserves enough room below artwork.
2. **Bottom navigation.** One rounded 64dp dock, three equal targets, visible localized labels, one sliding selection pill. Visual order remains Home/Profile/Search; callback indices remain 0/2/1. SafeArea, bottom content clearance, repeated-tab callbacks, selected semantics, and reduced-motion behavior are preserved. The maximum dock width is 520dp.
3. **Floating glass.** Chrome keeps its bounded 16dp blur (dock/overlays 20dp). Chrome fill is now 80% light / 88% dark; dock fill is 76% / 86%. A brighter internal top sheen makes the thin rim visible. Shadows are neutral black with restrained opacity. Static cards retain zero blur. Shared back/title/menu/language/dialog surfaces inherit the refinement. Reader arrows now use the same glass material and supporting tint while retaining their 56dp targets and callbacks.
4. **Child delight.** Home continuation labels, progress and section icons use supporting color. Discovery chips do too. Profile has coral Signature streaks, violet points and badge shelf, jade favorites and completed reading-day accents. Badge art and reward rules are unchanged.
5. **Light atmosphere.** Two low-opacity radial washes and a single flower outline are painted on the page ground for Auth, Profile, Settings and About. Home's existing radial atmosphere now uses the supporting accent. This is a fixed painter, not a repeated pattern or scrolling blur.
6. **Signature.** The warm cream/gold identity remains, with jade progress/navigation, coral streak accents and muted violet rewards. Previously lightened dark backgrounds and surfaces are unchanged.
7. **Theme personality.** Supporting colors and reward colors are authored separately; they do not all fall back to gold. Light/dark supporting pairs are listed below.
8. **Auth.** The existing layout, logo size, copy, navigation and forms remain intact. Jade/violet ambient light and the faint flower outline provide identity around the logo/headline without adding an illustration or changing authentication logic.
9. **Story readability.** List-card descriptions use more leading and a denser artwork scrim. Discovery descriptions increase from 12.25 to 13.2dp with 1.35 line height. Rail height measures localized title/description text; enlarged text also receives wider cards, preventing artwork overlap and reducing awkward long-title wrapping. Essential copy remains available without line truncation.
10. **Theme picker.** Card padding 18→14dp, preview padding 12→9dp, preview gap 16→10dp, swatch gap 12→8dp, swatch height 28→20dp. This saves about 32dp per standard card while retaining the name, mood, miniature preview, swatches and selection state.
11. **Responsive results.** English 390dp and 360dp; English/Hindi/Kannada 320dp at 1.5× text; tablet 800×1100 at 1.5× text. Both appearances pass. Scrolling remains available for tall translated Auth/Settings/picker content. Inspected representative Home, Profile, Auth, Settings, story rail, picker and dialog images. No render overflow exceptions in the review suite. Existing broad theme/language screen tests also pass.
12. **Files.** Application and test changes are listed below. No service, Firebase, Firestore, native Android, story data, translation, narration, page-curl, zoom or progression implementation was edited.
13. **Analyzer.** `flutter analyze`: no issues.
14. **Full tests.** `flutter test`: 611 passed, 34 skipped, 0 failed. Skips comprise the 24 opt-in review cases and 10 pre-existing conditional cases. Focused interaction tests verify all dock targets, Search selection, animation, scrolling clearance and localized discovery artwork/text separation. Contrast tests enforce ≥4.5:1 for existing text roles and now supporting/reward text against their authored tinted surfaces. This does not substitute for physical-screen contrast measurement over every possible image.
15. **Visual review.** The original 22 baseline captures are preserved. Six viewport/language configurations each run 24 review cases (including palette sheets); the gallery publishes 132 screen renders plus two palette sheets, paired where appropriate against the previous polish baseline. Focused crops are not retouched. `git diff --check` passes.
16. **Physical device.** `flutter devices` found Windows, Chrome and Edge only. No Android device was connected. Actual Android blur, GPU frame timing, physical-screen readability and device-specific safe-area behavior remain unverified.

| Theme | Supporting accent, light / dark | Reward accent |
|---|---|---|
| Signature | Jade `#246C60` / `#8FD6BF` | Muted violet |
| Peacock | Blue `#235FC3` / `#A4BEFF` | Amber |
| Forest | Leaf `#3D703E` / `#B2DBAC` | Terracotta / peach |
| Lotus | Jade `#29756B` / `#78C4B4` | Violet |
| Mango | Teal `#276B75` / `#93D7DD` | Coral |
| Ruby | Copper `#945B30` / `#E6AC72` | Jade |
| Amethyst | Orchid `#A13BC4` / `#E4ACF4` | Teal |
| Ocean | Teal `#086C72` / `#8BDFD6` | Copper / peach |

Changed application files:

- `lib/theme/app_theme.dart`
- `lib/widgets/glass.dart`
- `lib/widgets/glass_nav_cluster.dart`
- `lib/widgets/decorations.dart`
- `lib/widgets/home_story_cards.dart`
- `lib/widgets/profile_sections.dart`
- `lib/widgets/story_list_card.dart`
- `lib/widgets/theme_picker.dart`
- `lib/screens/home_screen.dart`
- `lib/screens/profile_tab.dart`
- `lib/screens/search_tab.dart`
- `lib/screens/auth/auth_screen.dart`

Changed tracked tests:

- `test/color_theme_test.dart`
- `test/glass_nav_cluster_test.dart`
- `test/search_discover_redesign_test.dart`

Local review tooling also updated: `test/visual_polish_review_test.dart` (additional widths/palette gallery) and `tool/visual_polish_review.ps1` (configurable output directory). These files and `.codex-renders/` are already ignored by the repository. The task-specific final render/compose scripts and logs are under `.codex-renders/refinement/`.

Reproduce the local review from the repository root:

```powershell
& .codex-renders/refinement/run-final.ps1
& .codex-renders/refinement/compose.ps1
```

The compose script preserves the original BEFORE directory. Do not overwrite it with the final UI.

Workspace note: assets/logo/app_logo.png became modified during this task outside this refinement's edits. It was left untouched and is not included in the file list above.
