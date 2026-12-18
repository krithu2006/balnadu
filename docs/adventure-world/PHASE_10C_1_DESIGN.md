# Phase 10C.1 Lanchhana Forest

## Experience

A child enters through the banyan or its name and reaches an illustrated clearing dedicated to the 24 Tirthankaras and their identifying emblems. Hindi, Kannada and English share the same underlying associations. Four paths are available immediately. The original Jina Trails map and the Read experience retain their artwork, navigation and behavior.

The visual palette uses leaf ink #193A2F, banyan bark #492E23, parchment #FFF2D5, bronze #A16432, shade green #345746 and petal rose #A34A61. Lora and existing script-specific display fonts create a storybook title. Body text uses existing locale fonts. Use an uninterrupted forest scene and a trail directory with small, individually labeled actions. A grid of dashboard cards would conceal the painting. Each mode gets a spatial mechanic, and shares native focus, buttons and floating glass.

```text
[ back   Lanchhana Forest ] fixed sampled lenses
[ ancient banyan and path                  ]
[   Hunt            Pair                  ] signs
[   Trail           Album                 ] signs
[ difficulty choice and entry details     ] scroll
```

Symbol Hunt positions four or more relief plaques over a clearing with an equivalent labeled list. Correct or incorrect feedback reveals the association and an observation about the emblem. Find the Pair keeps name and emblem columns present, with confirmed pairs identified through text and marks. Trail presents consecutive names on a winding row of carved signs, with drag handles and move buttons. The album opens any of 24 leaves directly from its index. Completion offers replay and a return to the forest. There are no timers, penalties or currencies.

Beginner uses four, Explorer five, Advanced six. Hunt and matching draw from the full catalog at advanced level. Trail chooses a contiguous interval and shuffles it. Use shuffled permutations with a rotation fallback when chance recreates the original order. All difficulty levels are immediately offered. Optional hints and explanations are available in every language.

## Content and access

The Phase 10C.1 edition follows the contemporary Digambara compendium hosted by the Vidyasagar institution and cross-checks against Shri Mahavirji and Digambar Jain Puja. Historical, sectarian, and translation disagreements are recorded openly. Kannada terminology and graphic treatment remain pending native-language and religious owner acceptance. Production requires explicit owner content approval. The independent review flag defaults off and is only reachable with the existing Adventure flag.

Original ImageGen environment paintings support the forest, clearing and trail, with authored emblem drawings where accuracy requires deterministic geometry. Plaques show iconography upright off the path. They are interpretation displays. No idol becomes a game piece. Each illustration is verified against the selected record and included in the artwork approval sheet.

## Implementation Plan

- Define stable catalog IDs, localized labels and source-backed explanations in the Forest namespace. Pin all 24 associations and sequence in tests. Document the permanent story-content boundary, with the existing Memory Garden migration deferred.
- Build pure session builders and interactions in the Forest package. Generate presentation order independently of catalog order. Verify hint selection, wrong answers and retry behavior, stable matching, sequencing and serialization.
- Bind a small versioned local preferences key to the captured child profile. Resume session and completion data after interruption, recheck profile and parental policies before interactions and writes, and avoid cloud, scores, and reading state.
- Integrate the four native experiences behind the two compile-time flags. Provide full-height touch targets, keyboard activation, reorder alternatives, large-text reflow, read-only feedback announcements and motion that pauses whenever the forest is covered, backgrounded, or reduced.
- Capture actual Flutter screens and three interactions. Run targeted tests, analyze, and run one complete default regression. Build the review APK with both existing flags and the Forest flag. Package evidence separately from the APK and verify the requested branch tip.

## Implementation decisions

The entrance uses the existing sampled navigation lenses, an illustrated clearing, and four ordered wayfinding rows. Hunt places plaques beside the path. The same event handlers support the labeled list. Pair uses independently ordered columns and provides visible emblem names when requested or when accessibility text is large. Trail places name plaques over the dedicated path illustration and supports both drag and move buttons. Distinct lotus shapes and the named options keep color from being the sole cue. The album labels the Digambara edition and has no activity gate.

The review route uses existing profile and parental policies. The Forest board owns game state in a dedicated namespace. A versioned local preference key is bound to the captured child and account space. Saves are ordered per key and check the captured owner immediately before writing. Boards keep their exact pool and order and can resume per activity and difficulty. There are no writes through the cloud tracker. A shared reader-quiz engine would simplify scoring but would couple this game to the wrong content and activity conventions. A standalone database would add a second persistence dependency for a bounded local model.

Beginner, Explorer and Advanced use 4, 5 or 6 entries. Their pools reach the first 8, first 16 or all 24 entries, respectively. Hunt changes the plaque permutation per question. Each level has a short, untimed round. The remaining artwork and religious release checks are tracked in the content review table.

The Adventure build without the Forest flag still opens the banyan preview. Adventure plus `BALNADU_LANCHHANA_REVIEW=true` activates the owner-review route. No production content approval has been recorded.
