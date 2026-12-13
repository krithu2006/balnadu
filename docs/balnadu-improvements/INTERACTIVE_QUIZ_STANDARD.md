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

## Review, approval and verification

The Phase 9C fixtures are available in a local build with
`--dart-define=BALNADU_PHASE_09C_QUIZ_REVIEW=true`. That build routes the review
variants through the real completion card, quiz and answer review. Practice
scores remain in the open attempt. The default build routes the approved
content.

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
