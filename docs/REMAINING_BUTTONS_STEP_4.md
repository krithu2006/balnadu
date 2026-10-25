# Balnadu — remaining button inventory after Step 4

Audit date: 25 October 2026 (Asia/Calcutta). This inventory is a source audit of production Flutter controls. It records future work; it does not approve changes outside About/Help and does not claim physical Android verification. The authoritative per-control table is `.codex-review/about_help_spring/REMAINING_BUTTONS_MATRIX.csv`, also delivered in the portable review ZIP.

## Scope and counting

The matrix uses the six requested classifications verbatim: **Eligible ordinary tap control**, **Already animated sufficiently**, **Protected**, **Gesture-sensitive**, **Destructive or state-sensitive**, and **Outside Step 4 scope**. “Widget Class” identifies the actual implementation; “Classification” identifies its review category. Source locations use one-based lines, with method landmarks or additional callsites where a family spans several controls.

Each row describes one named action or repeated control family, not every possible runtime instance. The seven daily-reading target chips and four weekly screen-time choices are enumerated individually. Quiz choices, catalog story-progress cards, password visibility controls, and PIN digits remain families because their instance count depends on the current screen, question, data, or form. The matrix explicitly lists these repetitions. No claim is made that its row count equals the number of buttons simultaneously visible in the app.

The integrated matrix contains **148 audit rows**: 20 Step 4 eligible ordinary tap rows, 30 outside-scope rows, 9 gesture-sensitive rows, 59 destructive/state-sensitive rows, 10 sufficiently animated rows, and 20 protected rows. There are **80 future-review families**: 21 ordinary/out-of-scope route or entry controls and 59 state-sensitive families. Those 80 are not an approved implementation list. Profile, Home floating navigation, protected readers, shared reader utilities, and avatars are not candidates.

## About and Help audit

There is no independent Help screen. Help is the existing About section; FAQ is its native modal bottom sheet.

| Component | Before | After Step 4 | Reason / boundary |
| --- | --- | --- | --- |
| Three contributor rows | Native InkWell plus explicit button semantics; external LinkedIn launch | Local reuse of `SpringPressFeedback`; same names, artwork/crops/order/URLs and external launch | Ordinary deliberate tap; no shared contributor system elsewhere |
| FAQ, Contact, Report, Share, Licenses | Existing actionable `_AboutRow` InkWell | Local press scale, original callback ownership | No store link or destination invented; Share's existing async guard retained |
| About Back | Shared native `FloatingPageHeader` / `RoundGlassBackButton` | Unchanged; deliberately excluded | Shared back button also serves locked readers; neither shared source file is modified |
| FAQ headers 1–4 | Native InkWell plus 180 ms expansion rotation/crossfade | Header-only press scale; existing answers and expansion preserved | Existing state indication remains the expansion system |
| FAQ headers 5–12 | Absent | Eight useful question/answer pairs explicitly requested by the user; same local header treatment | Additive Help content; existing FAQ answers and story translations unchanged |
| Rate, Mission, Stories, Languages, Privacy, Version | Static rows with `onTap == null` | Unchanged static rows | There is no valid action to acknowledge |
| FAQ sheet drag handle, scroll, barrier and swipe dismissal | Native sheet/scroll gestures | Preserved | Gesture-sensitive; no whole-sheet spring |
| Licenses destination internals | Flutter-generated LicensePage | Preserved framework controls | Do not rebuild a framework screen merely to add spring feedback |

About has no app-owned ordinary OK/Cancel informational dialog buttons. Its ordinary actions open the FAQ sheet, native/framework destinations, external handlers, or share UI. A general dialog-wide wrapper would expand scope into authentication, destructive operations, progress celebrations, or readers. None is justified by this audit.

## Remaining control families by area

| Area | Exact source / classes | Remaining actions and decisions |
| --- | --- | --- |
| Welcome | `lib/screens/auth/auth_screen.dart`; `_WelcomePage`, `_GuestAction`, `_AuthScreenState` | Begin, existing-account entry, expired-session acknowledgement, Continue as guest. Entry navigation could be reviewed first; guest/session actions require authentication-state tests. |
| Authentication forms | Same file; `_AccountPageState`; `lib/widgets/auth/auth_components.dart` (`AuthPrimaryButton`, `_AuthTextFieldState`) | Back, forgot-password entry, Create/Log in submit, Google sign-in, switch form, password/confirmation visibility. Preserve validation, autofill, focus, busy/loading disabling and provider ownership. Text entry itself is not a spring-button candidate. |
| Authentication feedback and account section | `lib/widgets/auth/auth_feedback_banner.dart` (`AuthFeedbackBanner`); `lib/widgets/auth/account_section.dart` (`GoogleAuthButton`, `AccountSection`, `_AccountActions`) | Retry, Google sign-in, More options, Change password, Sign out. Separate authentication approval; changing a shared AuthPrimaryButton globally would affect every auth flow. |
| Credential dialogs | `password_reset_dialog.dart` (`_PasswordResetDialogState`); `change_password_dialog.dart` (`_ChangePasswordDialogState`); `password_dialog_components.dart` (`PasswordSuccessDialog`) | Send reset link, reset Cancel, Save password, change Cancel, success Done. Even Cancel/Done belong to guarded credential flows; they are not generic utility confirmations. |
| Cloud conflict | `lib/widgets/auth/cloud_sync_conflict.dart` (`CloudSyncConflictDialog`); `lib/auth/auth_gate.dart` (`AuthGate`) | Use account data, Keep device data, Review conflict banner. High risk because the action chooses persisted data; no rollout without conflict/lifecycle tests. |
| Family Dashboard ordinary routes | `lib/screens/family_dashboard_screen.dart`; `FamilyDashboardScreen`, `_StoryProgressHeader`, `_AllStoryProgressScreen`, `_StoryProgressCard` | Back, See all progress, all-progress Back, each story-progress card. Native route behavior remains; profile switch entry needs additional profile/session review. |
| Family Dashboard preferences | Same file; `_DailyReadingTarget`, `_WeeklyScreenTimeControl`, `_LimitChip`, `_QuietHoursControl`, `_ParentControlRow`, `_StayInformedCard` | Daily targets 0/10/15/20/30/45/60; weekly choices 0/2/4/7; quiet-hours range editor; native switches. State-sensitive; preserve horizontal cancellation and native pickers. Current weekly screen-time tracking is explicitly pending, not an enforcement promise. Switches remain native and are not ordinary button-scale candidates. |
| Family Dashboard operations | Same file; `_shareProgressReport`, `_resetProgress` | Share report, Reset entry, Cancel reset, Confirm reset. High-risk child-progress/data context; future review must preserve PIN checks and original operation completion. |
| Parent access / recovery | `lib/screens/parent_gate_screen.dart`; `_NumericKeypad`, `_PinKeypadScaffold`, `_PinUnlockScreenState`, `_QuestionChoice`, `_SecurityQuestionSetupScreenState`, `_ForgotPinScreenState` | 0–9 digits, backspace, Back/Close, Forgot PIN, recovery-question choices, Save & finish, Verify recovery. High risk: auto-advance, attempts/cooldown, busy state, device-only recovery persistence. Do not place tactile hooks on individual secret-input keystrokes. |
| Classic quiz | `lib/screens/quiz_screen.dart`; `QuizScreen`, `_QuestionView`, `_OptionTile`, `_ScoreView` | Back, result Share, Home, Play again remain review candidates. Answer tiles already animate selected result colors, correct bounce/star burst and wrong-answer shake; do not stack another system automatically. |
| Interactive quiz / activities | `lib/screens/interactive_quiz_screen.dart`; `_InteractiveQuizScreenState`, `QuizReviewScreen` | Back, Hint, Submit/Confirm/Order/Matches, Next, ordering Up/Down, review saved answers, Retry, return to Story/Comic, Home, review Back. Choice/matching cards already animate state. Drag handles are gesture-sensitive. Scoring, progression and saved answers are untouched. No other standalone production activity screen was found. |
| Quiz introduction | `lib/screens/quiz_intro_screen.dart`; `_QuizIntroScreenState` | Full-screen tap-to-continue races a guarded 1800 ms auto-route and already has a 650 ms elastic intro. Leave the existing sequence; do not spring-scale the whole screen. |
| Home utility menu | `lib/screens/home_screen.dart`; `_MenuEntry`, `_HomeLanguageEntry`, `_showHomeMenu` | Switch child, Parents, Settings, About, Close, language trigger/three options remain outside Step 4. These utility controls are distinct from locked floating navigation; future scope must explicitly reopen the Step 2 file and preserve parent lock and popup anchoring. |
| Settings residual utilities | `lib/screens/settings_screen.dart`; `_importData`, `_confirmReset`, `_NotificationSettingsControls`, `_ExpandableSettingsRow` | Restore Cancel/Confirm, Reset Cancel/Confirm, system-notification settings snackbar. State-sensitive and previous-step source frozen. Advanced narration already rotates/expands. Existing native switches/sliders and preview segmented controls remain native. |
| Legacy reusable story controls | `lib/widgets/story_card.dart`; `StoryCard`, `_ModeButton`, `_JourneyTile` | No production instantiation found by repository search. Existing PressableScale branch and native Start over controls stay unchanged. Establish a live callsite before planning migration. |
| Quiet-hours blocker | `lib/widgets/quiet_hours_blocker.dart`; `QuietHoursBlocker` | Deliberately non-dismissible, no buttons. No new escape or fake control should be added. |
| Developer Motion Lab | `lib/dev/motion_lab/*` | Intentional test examples, separate developer entry point; excluded from production rollout and production haptics. |

## Protected exclusions and shared-widget risks

Profile includes its own actions/dialogs, shared Profile sections, My Avatar/photo workflows, profile switcher and avatar-family controls. These are recorded as protected exclusions, not future button candidates. Locked floating Home navigation includes all destination, lens/drag, tooltip and selection behavior. All reader mechanics, Page Curl, Vertical Flow, page-wheel selection/haptics, narration, comic magnifier/popup/zoom and reader options remain protected.

| Shared surface | Locked/current consumers | Safe boundary |
| --- | --- | --- |
| `FloatingPageHeader` → `RoundGlassBackButton` | About, Family, quizzes, parent routes, Settings, All Stories, Story Detail, Story Reader and Comic Reader | About Back is excluded in Step 4; both shared files and every default/callsite remain unchanged. Any future local opt-in requires its own scoped request. |
| `GlassSurface`, `GlassSurface.chrome/overlay`, `RoundGlassBackButton`, navigation in `glass.dart` | Broad app and protected navigation/readers | Do not spring-wrap a shared material or navigation primitive globally. |
| `LanguageSelectorMenu`, `showReadingStyleSelector` / `_ReadingStyleOption`, `ThemePicker` | Step 3 Settings opt-ins and untouched readers/Home consumers | Preserve existing default-false flags and every approved Step 3 branch. |
| `showGlossaryPopup` / `_GlossaryCardState` | Reader vocabulary taps and Profile learned words | Close remains a protected/shared exclusion; opening records learned progress. |
| `showBadgeUnlockedDialog` / `_BadgeUnlockedDialog` | ProgressService, sequential badge unlocks | Celebration Close is not an independent safe utility action. Preserve progress-driven sequencing. |
| `AuthPrimaryButton`, `AuthFeedbackBanner`, `PasswordSuccessDialog` | Welcome/forms/provider/reset/change-password/error flows | Separate authentication review, never a global press wrapper in Step 4. |
| `decorations.PressableScale` | Legacy StoryCard branch | Existing AnimatedScale implementation remains; do not replace or stack globally. |

## Recommended future rollout order

1. **Pure navigation first:** Welcome entry buttons and ordinary Back/form-switch/More-options routes, then Family See all and story-progress navigation. Use local opt-ins, native semantics, unchanged bounds, disabled states and scroll-cancellation tests. Request explicit scope approval before edits.
2. **Utility and result routes:** Home utility menu (separate from floating navigation), read-only quiz answer review, quiz Home/return routes and ordinary Close/Done actions only after their owning flow is reviewed. A familiar label alone is not evidence that a dialog is safe.
3. **Choice/settings flows:** Family targets and quiet-hours range entry, interactive quiz Hint/Next/reordering buttons. Verify persistence, submission guards, horizontal/vertical arbitration and native picker ownership; preserve existing choice animations.
4. **Authentication and data last:** Guest/sign-in/provider credentials, parent PIN/recovery, account sign-out, cloud conflict, progress sharing/reset and backup restore. Require operation-specific tests and separate approval. Never alter authentication, scoring or persistence merely to add press feedback.

No automatic future rollout is scheduled or started. The present task stops after Step 4.

## Verification limits and haptic handoff

Repository searches inspected explicit callbacks (`onTap`, `onPressed`, `onLongPress`, `onChanged`, `onSelected`), native controls, shared classes and callsites. This is not a dynamic census of every Flutter-generated dialog, operating-system sheet or future data-created option. Source inspection establishes ownership and existing feedback; runtime tests, pixel comparisons, build results and hardware limitations are documented in the Step 4 implementation report and validation JSON.

The pre-Step-4 baseline includes the uncommitted completed Step 3 work. Preservation must be checked against `.codex-review/about_help_spring/step4_baseline.json`, not only Git HEAD. Only the About implementation and the additive FAQ translation registration alter existing production files; shared header, glass and spring-component sources remain byte-identical. The language-service registration requires a scoped comparison; an entire-file byte-identity claim for that file would be inaccurate.

The final source comparison is `.codex-review/about_help_spring/protected_source_comparison.json`: **1,074** baseline files compared, **1,072** byte-identical, with only `lib/screens/about_page.dart` and `lib/services/language_service.dart` changed. **140 of 142** baseline library files are byte-identical; the one new library file is `lib/data/help_faq_translations.dart`. All **12** pre-existing Step 3 files match the working-tree baseline. Removing exactly one additive Help import and three map-spread lines restores the language-service baseline SHA-256, including line endings; the 16 new q/a keys (5–12) overlap no existing translation key. Existing About support/link/share/error helpers and contributor identity/asset/URL/crop/order declarations also match. These are source guarantees; they do not assert that newly added FAQ rows have the same pixels as an absent row.

The haptic handoff is `.codex-review/about_help_spring/HAPTIC_HANDOFF.md` and is included in the portable ZIP. It preserves the existing reader-wheel `selectionClick`; H1–H4 remain future work. No new production vibration, central service, preference, default On/Off decision, or haptic call inside `SpringPressFeedback` is part of Step 4.
