# Evolving avatar artwork

Generated with the built-in imagegen tool, one PNG per character stage.
Final files live in `assets/images/avatars/`. All are square RGBA PNGs,
1254 × 1254 pixels, with the original generated alpha preserved.

## Shared prompt direction

Premium warm, friendly 2D children's educational illustration for Balnadu,
ages 6–12. Soft cel shading, simplified shapes, expressive faces, clean
silhouettes and restrained natural colors. Transparent background, centered
whole character, circular-safe framing and readability at 48–96dp. No text,
numbers, watermarks, scenes, clothing, props, crowns, weapons, religious
symbols, sticker borders, neon, glow, photorealism or 3D emoji. Preserve the
same character identity as it grows. Use the first ginger kitten as the
visual-style reference for the collection.

The initial cat prompt specifies a small curious ginger kitten, cream muzzle
and chest, amber eyes, three forehead stripes, seated posture and a curved
striped tail. Subsequent prompts share the direction above, plus:

- **cat_level_2.png:** Same ginger kitten grown into a young confident alert cheerful cat, longer body, slightly smaller head proportion, upright attentive pose, preserve amber eyes cream chest and muzzle three forehead stripes and striped curling tail.
- **cat_level_3.png:** Same ginger cat grown mature, clever calm accomplished, visibly adult taller graceful body, smaller head proportion and composed relaxed eyes, preserve amber eyes cream chest and muzzle three forehead stripes striped tail.
- **rabbit_level_1.png:** Small sweet shy curious young rabbit, warm ivory fur, soft taupe ear tips and paws, rosy inner ears, hazel eyes, seated compact body with long upright ears, Gentle Explorer.
- **rabbit_level_2.png:** Growing young adventurous ivory rabbit, taupe ear tips and paws, rosy inner ears hazel eyes, taller upright posture and bright confident expression, Gentle Explorer.
- **rabbit_level_3.png:** Mature composed experienced ivory rabbit, taupe ear tips and paws rosy inner ears hazel eyes, graceful adult body with smaller head proportion, calm confident eyes, Gentle Explorer.
- **deer_level_1.png:** Young gentle innocent chestnut fawn, cream muzzle and chest, a few ivory back spots, brown eyes, big ears, no antlers, calmly seated, Calm Seeker.
- **deer_level_2.png:** Growing graceful attentive chestnut deer, cream muzzle chest few ivory back spots brown eyes big ears, small simple budding antlers, taller seated pose, Calm Seeker.
- **deer_level_3.png:** Mature serene wise elegant chestnut deer, cream muzzle chest few ivory back spots brown eyes big ears, modest balanced branched antlers entirely inside safe circular composition, adult graceful seated pose, Calm Seeker.
- **elephant_level_1.png:** Small friendly slate gray elephant calf, warm pink inner ears, short gently curled trunk, dark brown kind eyes, compact seated pose, no tusks, Wise Helper.
- **elephant_level_2.png:** Young confident dependable slate gray elephant, warm pink inner ears gently curved longer trunk dark brown kind eyes, taller seated pose and stronger body, no tusks, Wise Helper.
- **elephant_level_3.png:** Mature peaceful wise slate gray elephant, warm pink inner ears long gently curled trunk dark brown calm eyes, adult strong seated body smaller head proportions, no tusks, Wise Helper.
- **peacock_level_1.png:** Young bright peacock chick, muted teal blue head and chest, small three-feather crest, compact turquoise green folded tail with only three modest eye feathers, warm amber eyes, tiny natural feet, Bright Achiever.
- **peacock_level_2.png:** Growing elegant peacock, muted teal blue head chest three-feather crest amber eyes, taller neck, developing rounded turquoise and green tail fan with seven simple eye feathers, tiny natural feet, Bright Achiever.
- **peacock_level_3.png:** Mature elegant composed peacock, muted teal blue head chest three-feather crest amber eyes, long graceful neck, beautiful restrained rounded turquoise green tail fan with eleven simple eye feathers and muted gold accents, fully inside circle, tiny natural feet, Bright Achiever.

The final Peacock Achiever was refined using Peacock Growing as the identity
reference: preserve cream facial patches, amber eyes, golden beak, teal wings
and crest; lengthen the adult neck and expand the restrained rounded fan.

## Runtime behavior

`AvatarResolver` derives Beginner / Growing / Achiever from 0 / 1–2 / 3+
distinct completed stories. Completion uses the existing persisted final-quiz
record and matches the existing profile rank milestones. Replaying a story
does not increase the count. Resetting learning progress returns the avatar
to Beginner while preserving the selected family or gallery image.

The existing `avatarId` stores the family name, never an individual asset or
stage. The profile registry also writes `avatarMode`; the established photo
path remains the source of truth for custom mode, preserving older profiles.
Legacy presets become Cat, except the compatible Rabbit choice. Old backup
IDs remain accepted for migration. Gallery images always take precedence.

The UI uses a small inset and `BoxFit.contain`, with no image tint or glow.
The original streak/reward ring remains independent of avatar evolution.

## Integration and review

- Replaced the Profile picker with five illustrated family cards, previews at
  the child's current stage, personality labels and a short growth hint.
- Family creation uses the same five choices. Profile switcher thumbnails and
  the existing Family Dashboard thumbnail resolve each child's stage. The
  Family Dashboard layout has no changes.
- English, Hindi and Kannada labels and selection semantics are included.
- Theme colors apply to surfaces and outlines only, never the PNG artwork.
- Gallery picking and permanent photo storage remain unchanged. A nonempty
  photo path keeps custom mode through stage changes; choosing a family clears
  that mode using the existing cleanup flow.
- `assets/images/avatars/` is registered once in `pubspec.yaml`; Flutter's
  parent asset-folder registration does not include subfolders.
- No commit was made. Physical Android gallery permissions and on-device
  appearance remain for the owner's device review.

## Final asset manifest

- `assets/images/avatars/cat_level_1.png`
- `assets/images/avatars/cat_level_2.png`
- `assets/images/avatars/cat_level_3.png`
- `assets/images/avatars/rabbit_level_1.png`
- `assets/images/avatars/rabbit_level_2.png`
- `assets/images/avatars/rabbit_level_3.png`
- `assets/images/avatars/deer_level_1.png`
- `assets/images/avatars/deer_level_2.png`
- `assets/images/avatars/deer_level_3.png`
- `assets/images/avatars/elephant_level_1.png`
- `assets/images/avatars/elephant_level_2.png`
- `assets/images/avatars/elephant_level_3.png`
- `assets/images/avatars/peacock_level_1.png`
- `assets/images/avatars/peacock_level_2.png`
- `assets/images/avatars/peacock_level_3.png`

## Changed source and test files

- `docs/avatar-art-direction.md`
- `lib/data/avatars.dart`
- `lib/models/avatar_family.dart`
- `lib/models/avatar_option.dart` (removed)
- `lib/models/local_profile.dart`
- `lib/screens/family_dashboard_screen.dart`
- `lib/screens/profile_tab.dart`
- `lib/services/backup_service.dart`
- `lib/services/language_service.dart`
- `lib/services/profile_service.dart`
- `lib/services/progress_service.dart`
- `lib/widgets/avatar_family_chooser.dart`
- `lib/widgets/profile_avatar.dart`
- `lib/widgets/profile_sections.dart`
- `lib/widgets/profile_switcher_sheet.dart`
- `pubspec.yaml`
- `test/evolving_avatar_test.dart`

## Validation

- `flutter analyze`: no issues found.
- New avatar tests: 7 passed, covering the resolver, 15 asset decodes and
  transparency, persistence, migration, custom-photo mode, reactive Profile
  evolution, picker replacement, all three locales, 320px width and text
  scaling through 3x in light/dark surfaces.
- Complete `flutter test` suite: **212 passed** (90 seconds).
- Review artifacts: `artifacts/avatar-review/all-avatars.png`,
  `small-light.png`, `chooser.png`, and `profile-stage-1.png` through
  `profile-stage-3.png`. These local artifacts are ignored by Git.
- Raster widget tests may log missing Google Fonts; only that known font-fetch
  condition is filtered in the capture test, matching the existing raster
  tests. Ordinary layout tests use Flutter's deterministic test font.
