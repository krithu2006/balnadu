# BALNADU interactive quiz standard

Every completed story should have a quiz that checks understanding of its own
narrative. A reader reaches it through the optional **Take Quiz** action in the
existing golden lotus completion card. The story ID and the reading mode select
the quiz. An unsupported story ID has no quiz.

## Formats and learning goals

Aim for eight to ten short questions for children aged 6–12. Use a mix suited to
the story. Prefer meaningful events, causes, character choices and virtues that
the narrative demonstrates. Avoid questions that depend on obscure names or
numbers.

| Format | Authoring rule |
| --- | --- |
| Single choice and character or object recognition | Use clear answers and plausible alternatives. Add two or four illustrated choices when the artwork shows distinct answers. Give each image a localized visible label. |
| True or false | Use a short, verifiable statement. Explain the event after either response. |
| Multiple selection | List all accepted IDs. Tell the child to select all applicable choices. |
| Illustrated sequence | Use three or four unambiguous events with stable IDs in chronological solution order. The attempt shuffles cards. Support drag and visible up and down controls. |
| Matching | Author one obvious partner for every item. Shuffle the two sides independently. Support selection by tapping either with touch or keyboard navigation. |
| Scene identification | Show a complete Storybook illustration or a verified complete comic panel and give it a localized description. |
| Choose the right action | Tie a practical child-friendly choice to a virtue demonstrated in the story. Explain why the response fits the situation. |

## Variants and translations

- Check every answer against the registered source and compare Kannada source
  material when available. Record a Storybook scene reference and a Comic Book
  page or panel reference for each shared question. Leave a question out of the
  Comic variant when the relevant event or explanation is absent from the
  visible comic narrative.
- Reuse one source record when both variants support the same question. Keep
  separate attempt records using the existing Storybook and Comic quiz IDs.
- Give every question, answer, event and pair member a durable semantic ID.
  Grade IDs, preserving exact pair relationships and event order. Preserve
  published IDs and scoring when updating translations or display order.
- Keep Kannada, English and Hindi equivalent in meaning, answer, feedback and
  difficulty. Verify the prompt, labels, image descriptions, controls, results
  and answer review in all three. Use naturally wrapping text at accessibility
  sizes.

## Illustration, motion and feedback

- Use bundled, approved assets and native aspect ratios. Reserve the frame
  before decode, use contained fitting and preserve the complete composition.
  Check the painted frame as well as the source artwork. Follow the
  [artwork standard](ARTWORK_STANDARD.md).
- Use the existing glass surfaces, theme palettes, static lotus ornament and
  progress UI. Keep at least 48 dp for action controls and keep meaning
  available through text or icons alongside color.
- Follow the [Liquid Glass standard](LIQUID_GLASS.md) and Phase 5 motion. Use the
  established press spring, question transition, feedback reveal and result
  reveal. Honor both reduced-motion signals and the haptic preference.
- Confirm the child’s choice once. Explain the event or virtue with simple
  language, show the correct response after a mistake, and allow the child to
  continue. Reuse progress, achievements, review and retry. Religious worth
  has no relationship to score.

## The illustrated quiz journey

Use the existing locale-aware BALNADU type family and palette roles. Signature
uses warm paper, brown ink, gold and a quiet teal accent. Peacock and the other
themes resolve the same visual roles through their own light and dark palettes.
Keep the immersive, limited palette of a storybook page.

- The existing introduction gives the approved cover the most space. Show the
  story, reading mode, number of questions, a relevant virtue and a visible
  start action. Allow children to go back. Pause automatic advancement with
  reduced motion, accessible navigation or enlarged text.
- Place the question and artwork close together. Use an outlined lotus for the
  current step, filled petals for submitted answers and a quiet tone for
  upcoming steps. Announce the current question, total and completed count.
  Count every submitted answer toward the journey.
- Give illustrated choices paired glass frames when room permits. Use the
  same image proportions in either column and stack the cards at larger text
  sizes. When the visible labels are picture numbers, expose equivalent visual
  descriptions through semantics.
- Give regular choices spacious text-first glass cards with neutral letter
  markers where helpful. True and false use equal-size cards with equally
  styled symbols. Stack them at enlarged text sizes. Selection reflects the
  child's choice and answer validation appears only after submission.
- Arrange matching as two columns when both sides remain legible. Show linking
  state text and icons. Stack the columns when a narrow viewport or enlarged
  text benefits from full-width labels. Use whole story illustrations only when
  the pictured subjects are distinguishable.
- Give each linked pair a shared number, accent and spoken partner label.
  Keep dimensions stable when linking. Animate connections in the gutter
  and preserve pair numbers in the narrow stacked view.
- Sequence cards use compact contained art, a visible step number and arrow
  controls. Keep the drag handle accessible to touch and the arrows available
  to keyboard and screen-reader users. Keep the native drag settling motion.
- After an ordering submission, show the selected sequence and the correct
  sequence as ordered illustrated rows, with the explanation near them.
- Keep the primary question action in a safe bottom area. Show explanations in
  the scrolling question, with a short reveal and a lotus for correct answers.
  The result pairs a lotus medallion and the cover with the correct count,
  score, virtue tags and existing review and return actions.
- Keep the action just below short questions and accessible below the bounded
  scroll area for longer questions. At enlarged text sizes give the localized
  title a full-width wrapping lane beneath the navigation controls. Honor the
  user's text scaler and both reduced-motion settings.
- Use paint-only glass on repeated cards and bounded blur for the introduction
  and result feature surfaces. Keep static lotus and vine arrangements behind
  content and vary their placement with the stage. Decode artwork at its
  painted width and avoid idle animation.
- Show educational percentage, correct-answer count and raw quiz points
  separately. Keep the raw answer denominator from the attempt. Profile
  distinguishes educational results per reader from the existing Story points
  contribution and the separate classic history.

## Replayable practice games

Memory boards show all illustrations before the child elects to hide and
shuffle them. Keep discovered pairs visible, allow only two unresolved flips,
and turn a mismatch back after a brief observation period. Provide optional
description clues and allow the child to leave at any time.

Picture puzzles use four equal pieces from the same approved scenery or
exterior image. Keep a reference preview available, offer drag and tap swaps,
and expose piece and destination descriptions. Keep sacred figures out of
puzzle crops. Practice games work offline and never write score, reward or
notification data. Keep them under the explicit review flag until approved.

## Review, approval and verification

The Phase 9C fixtures are available in a local build with
`--dart-define=BALNADU_PHASE_09C_QUIZ_REVIEW=true`. That build routes the review
variants through the real completion card, quiz and answer review. Practice
scores remain in the open attempt. The default build routes the approved
content.

After owner approval, add the specific story ID and `QuizVariant` to
`approvedPhase09cVariants` in the quiz repository and verify the default-build
reader entry and score path before release. The allowlist starts empty for the
ten active stories. The review build keeps all quiz attempts in memory.

Store each variant's original point total with its latest and best score.
Existing ten-question interactive records can omit the total in serialized
data. Preserve the classic result as separate history when the first
interactive result for that story is recorded. The best raw contribution
retains its original denominator. Achievement qualification can use any
recorded variant's own ratio. If a future bank changes the number of questions,
allocate an explicit new history key and verify its review route and backup
compatibility before release.

Require owner approval by story and variant before exposing new content to
children. Review the original source, all three translations, answer IDs and
artwork together. When promoting a variant, verify the migration from legacy
scores, the effect of unequal question totals on shared progress, and the
existing latest and best score behavior. Use the current profile and workspace
ownership checks, offline assets and progress service.

Run analysis, focused quiz and reader tests and a complete regression suite
after shared changes stabilize. Exercise both reader entry points and optional
dismissal, correct and incorrect answers, duplicate taps, shuffling, locale
switches, non-drag controls, retry, persistence, child and account switches,
route dismissal, interruption, offline behavior, and reduced motion. Capture
real Flutter frames at 320, 360, 390 and 430 dp across light and dark palettes
and large text. Identify widget-harness evidence and physical-device evidence
separately.
