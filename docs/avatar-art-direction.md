# Avatar collection and art direction

Balnadu has 15 built-in families and 45 final transparent square PNGs in
`assets/images/avatars/`. The original Cat, Rabbit, Deer, Elephant and Peacock
files remain unchanged. The 30 new files use the pattern
`{lotus,tree,sun,moon,book,lamp,pencil,mountain,star,kite}_level_{1,2,3}.png`.
The contact sheet at `artifacts/avatar-review/collection-all-45.png` shows
all families and forms. The PNGs were checked for alpha, a square canvas and
readability inside a circular profile frame.

## Art brief

The new images were generated with the built-in image generation tool using
the existing Cat art as a style reference, and each previous form as the
identity reference for its next form. Shared direction: warm, polished 2D
children's illustration for ages 6–12; soft shading, expressive but calm
faces where appropriate, clean silhouette, transparent background, centered
and circular-safe. No text, watermark, photorealism, neon, sacred figure or
religious symbol. Stage prompts specify visible maturation:

| Family | Curious | Growing | Wise |
| --- | --- | --- | --- |
| Lotus | Closed bud | Larger bud | Open radiant bloom |
| Tree | Small sapling | Branching tree | Full leafy tree |
| Sun | Soft small rays | Fuller warm rays | Layered rays and gentle radiance |
| Moon | Small crescent | Larger crescent | Full moon |
| Story Book | Simple closed book | Refined closed book | Open illustrated book |
| Wisdom Lamp | Small clay lamp | Larger patterned lamp | Ornate mature lamp and brighter flame |
| Pencil | Young pencil | Refined pencil | Polished mature pencil |
| Mountain | Small summit | Multiple peaks | Majestic snow-capped range |
| Star | Soft star | Brighter star | Faceted radiant star |
| Kite | Simple kite | Richer kite | Refined kite with longer flowing tail |

Existing artwork is never theme-tinted. Avatar previews decode near their
display size; the collection grid loads only the current form per visible
card, plus the selected family's three evolution previews.

## Progression and unlocks

The child's global stage uses Balnadu's existing total quiz points: the sum
of the persisted result score for each distinct story. Each of the three
story quizzes awards up to 100 points. Curious is 0–99, Growing 100–199,
and Wise 200+. Switching families never changes the score or stage. Stage
thresholds live in `AvatarResolver` and unlock rules in
`AvatarProgressSnapshot`, both in `lib/models/avatar_family.dart`.

| Category | Family | Requirement |
| --- | --- | --- |
| Animals | Cat, Rabbit, Elephant | Starter |
| Animals | Deer | Longest reading streak reaches 3 days |
| Animals | Peacock | Complete one distinct story |
| Nature | Lotus | Starter |
| Nature | Tree | 15 minutes of recorded reading time |
| Nature | Sun | Earn 3 badges |
| Nature | Moon | Complete one comic |
| Learning | Story Book | Starter |
| Learning | Wisdom Lamp | Score at least 80% on a story quiz |
| Learning | Pencil | Learn 5 distinct glossary words |
| Adventure | Mountain | Complete 2 distinct stories |
| Adventure | Star | Reach 150 total quiz points |
| Adventure | Kite | Complete 2 stories and 1 comic |

The Special category exists in the model and is hidden until it has an
asset. No sacred Jain figure is used as a collectible.

## Behavior and persistence

Tapping the Profile avatar opens the dedicated My Avatar page. It shows the
current stage, truthful points to the next threshold, a three-form preview,
category filters and a lazy scrollable collection. Locked cards remain visible
and show their exact requirement on tap; the service also rejects locked
selection. One subtle evolution sheet is shown for each new stage and its
highest celebrated stage is persisted. Gallery images remain a separate
custom mode and do not evolve; selecting a built-in uses the existing photo
cleanup behavior.

Backup includes selected family, mode and celebrated stage, but excludes
device-specific photo paths. Unlocks and stage are recomputed from restored
progress. Old five-animal selections survive migration; generic preset IDs
from before the five-family release migrate safely to Cat, including IDs that
now name new families. Reset returns to Curious, re-locks milestone avatars,
falls back to Cat if the selected built-in becomes locked, and preserves a
custom photo. Profile, collection and unlock copy is localized in English,
Hindi and Kannada.

## Verification

The avatar tests decode all 45 images, check alpha and circular inset, verify
global progression, unlocks, selection, migration, gallery mode, reset,
backup, one-time evolution, and the 320dp collection in three locales with
large text and light/dark/system themes. The complete Flutter suite and
`flutter analyze` pass. Physical Android review remains with the owner.
