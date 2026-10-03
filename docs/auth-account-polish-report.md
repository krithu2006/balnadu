# Balnadu authentication/account polish

## Result

Auth/account labels, feedback, validation, password visibility labels, and relevant sync messages now use the existing GetX localization system in English, Hindi, and Kannada. Errors use a warm, bordered Balnadu banner with a text title, icon, and retry action. Password success states use themed dialogs, with no reset snackbar.

## Password reset

The login email is prefilled; a blank reset field receives autofocus. Empty/invalid addresses are rejected before backend calls. The submitted address retains its case and trims only surrounding spaces. The request remains awaited and duplicate submissions are blocked. Only backend success opens the localized reset confirmation with an OK button. Failure remains editable with friendly validation/network/rate-limit/generic copy and a Try again action.

The success copy remains conditional (“If an account exists…”) because this project's email privacy protection is enabled. Successful SDK completion cannot confirm account existence or inbox delivery. No Firebase configuration was changed in this pass.

## Password change

Only Firebase accounts reporting a password provider see Change password; Google-only accounts do not see it. Current/new/confirmation fields retain visibility toggles, an eight-character minimum, matching-password validation, loading and duplicate-submit guards, and keyboard scrolling. Current-password reauthentication precedes the update; a recent-login failure renews credentials once. The localized success is “Password changed” / “Your password has been updated successfully.” / “Done”. Passwords are not trimmed, logged, or stored.

## Confirmed invalid-login handling

The new AuthSessionCloudRepository wraps the existing repository at application wiring. Ordinary successful sync does not refresh or end a login. After an authorization failure, Firebase Auth verifies the current UID. Permission errors alone, network errors, and stale requests from another UID do not cause sign-out.

Confirmed unusable login errors end access through the existing auth gate and show “Please sign in again”, the password-change explanation, and a Sign in action. The SDK clearing its user before reporting the token-refresh error is also handled. Explicit session choices and UID guards prevent delayed failures from affecting a later account.

The existing workspace switch preserves the UID cache and guest-local cache. Tests verify that Account A progress remains recoverable, Account B starts separately, and guest progress remains intact. No progress is deleted or copied between workspaces.

## Scope

- Google Sign-In SDK implementation: unchanged. UI copy and auth-service recovery bookkeeping are localized/updated.
- CloudSyncService architecture and implementation: unchanged. Only application wiring adds the repository observer described above.
- Firestore schema, queries, and rules: unchanged.
- Guest/account isolation implementation, readers, comics, quizzes, package/project IDs, Android activities, launcher, and sharing: unchanged.
- AuthGate/Navigator structure: unchanged; its existing route shows the recovery prompt and normal entry pages.
- Nothing committed or pushed.

## Validation

- flutter analyze: no issues.
- Full flutter test: 611 passed, 0 failed, 10 existing skips.
- git diff --check: passed.
- Android debug build: passed. APK: [app-debug.apk](C:/Users/jaink/Program/balnadu/build/app/outputs/flutter-apk/app-debug.apk).
- Layout tests cover EN/HI/KN at 320dp with normal and doubled text, password dialogs with keyboard insets, and phone/tablet light/dark layouts.
- Regression tests cover mocked Google sign-in, guest behavior, UID isolation, reset timing/errors, reauthentication, password changes, confirmed-invalid recovery, and stale-account protection.
- Build success is not a manual device, reset-email-delivery, or inbox test.

## Files involved

Production auth/account files (including the preceding uncommitted password-polish work):

- [lib/data/auth_translations.dart](C:/Users/jaink/Program/balnadu/lib/data/auth_translations.dart)
- [lib/services/language_service.dart](C:/Users/jaink/Program/balnadu/lib/services/language_service.dart)
- [lib/services/auth_copy.dart](C:/Users/jaink/Program/balnadu/lib/services/auth_copy.dart)
- [lib/services/auth_service.dart](C:/Users/jaink/Program/balnadu/lib/services/auth_service.dart)
- [lib/services/auth_validation.dart](C:/Users/jaink/Program/balnadu/lib/services/auth_validation.dart)
- [lib/services/auth_session_cloud_repository.dart](C:/Users/jaink/Program/balnadu/lib/services/auth_session_cloud_repository.dart)
- [lib/main.dart](C:/Users/jaink/Program/balnadu/lib/main.dart)
- [lib/auth/auth_gate.dart](C:/Users/jaink/Program/balnadu/lib/auth/auth_gate.dart)
- [lib/screens/auth/auth_screen.dart](C:/Users/jaink/Program/balnadu/lib/screens/auth/auth_screen.dart)
- [lib/widgets/auth/auth_components.dart](C:/Users/jaink/Program/balnadu/lib/widgets/auth/auth_components.dart)
- [lib/widgets/auth/auth_feedback_banner.dart](C:/Users/jaink/Program/balnadu/lib/widgets/auth/auth_feedback_banner.dart)
- [lib/widgets/auth/account_section.dart](C:/Users/jaink/Program/balnadu/lib/widgets/auth/account_section.dart)
- [lib/widgets/auth/password_reset_dialog.dart](C:/Users/jaink/Program/balnadu/lib/widgets/auth/password_reset_dialog.dart)
- [lib/widgets/auth/change_password_dialog.dart](C:/Users/jaink/Program/balnadu/lib/widgets/auth/change_password_dialog.dart)
- [lib/widgets/auth/password_dialog_components.dart](C:/Users/jaink/Program/balnadu/lib/widgets/auth/password_dialog_components.dart)

Tests added or updated in the combined auth/account work:

- [test/auth/auth_localized_feedback_test.dart](C:/Users/jaink/Program/balnadu/test/auth/auth_localized_feedback_test.dart)
- [test/auth/auth_session_recovery_test.dart](C:/Users/jaink/Program/balnadu/test/auth/auth_session_recovery_test.dart)
- [test/auth/password_backend_test.dart](C:/Users/jaink/Program/balnadu/test/auth/password_backend_test.dart)
- [test/auth/password_flows_test.dart](C:/Users/jaink/Program/balnadu/test/auth/password_flows_test.dart)
- [test/auth/password_ui_test.dart](C:/Users/jaink/Program/balnadu/test/auth/password_ui_test.dart)
- [test/auth/email_auth_test.dart](C:/Users/jaink/Program/balnadu/test/auth/email_auth_test.dart)
- [test/auth/auth_overlay_test.dart](C:/Users/jaink/Program/balnadu/test/auth/auth_overlay_test.dart)
- [test/auth/fake_auth_backend.dart](C:/Users/jaink/Program/balnadu/test/auth/fake_auth_backend.dart)

## Localization keys

109 keys are added through authEnglish, authHindi, and authKannada in [auth_translations.dart](C:/Users/jaink/Program/balnadu/lib/data/auth_translations.dart), spread into the existing en_US, hi_IN, and kn_IN AppTranslations tables. That file contains every EN/HI/KN translation. Auth copy uses everyday language rather than SDK error codes or technical terms.

- `auth_sync_device_saved`
- `auth_sync_load_failed`
- `auth_progress_open_failed`
- `auth_account`
- `auth_guest`
- `auth_parent`
- `auth_guest_account`
- `auth_email_google`
- `auth_email_password`
- `auth_google_account`
- `auth_parent_account`
- `auth_local_progress`
- `auth_google_signin`
- `auth_more_options`
- `auth_sync_now`
- `auth_sync_retry`
- `auth_sync_review`
- `auth_signout`
- `auth_signing_in`
- `auth_reset_title`
- `auth_reset_description`
- `auth_reset_send`
- `auth_reset_success_title`
- `auth_reset_success_message`
- `auth_reset_error_title`
- `auth_reset_error_message`
- `auth_change_title`
- `auth_change_description`
- `auth_current_password`
- `auth_current_hint`
- `auth_new_password`
- `auth_confirm_new`
- `auth_confirm_new_hint`
- `auth_change_save`
- `auth_change_success_title`
- `auth_change_success_message`
- `auth_change_error_title`
- `auth_done`
- `auth_ok`
- `auth_cancel`
- `auth_try_again`
- `auth_signin_error_title`
- `auth_signin_error_message`
- `auth_signin_again_title`
- `auth_signin_again_message`
- `auth_signin`
- `auth_email`
- `auth_email_hint`
- `auth_password`
- `auth_password_hint`
- `auth_password_min_hint`
- `auth_name`
- `auth_name_hint`
- `auth_confirm_password`
- `auth_confirm_hint`
- `auth_forgot`
- `auth_login`
- `auth_create`
- `auth_create_title`
- `auth_welcome_back`
- `auth_create_description`
- `auth_login_description`
- `auth_already_account`
- `auth_new_here`
- `auth_google_continue`
- `auth_guest_continue`
- `auth_divider`
- `auth_back`
- `auth_wait`
- `auth_show_password`
- `auth_hide_password`
- `auth_logo`
- `auth_welcome_title`
- `auth_welcome_description`
- `auth_begin`
- `auth_have_account`
- `auth_parent_helper`
- `auth_guest_helper`
- `auth_opening`
- `auth_validate_name`
- `auth_validate_email`
- `auth_validate_email_required`
- `auth_validate_current`
- `auth_validate_password`
- `auth_validate_match`
- `auth_error_current`
- `auth_error_recent`
- `auth_error_session`
- `auth_error_password_provider`
- `auth_error_change_unavailable`
- `auth_error_email_exists`
- `auth_error_weak`
- `auth_error_attempts`
- `auth_error_network`
- `auth_error_other_provider`
- `auth_error_disabled`
- `auth_error_email_unavailable`
- `auth_error_generic`
- `auth_error_google_unavailable`
- `auth_error_account_unavailable`
- `auth_error_connection`
- `auth_error_signin`
- `auth_error_guest`
- `auth_error_signout`
- `auth_sync_pending`
- `auth_sync_syncing`
- `auth_sync_synced`
- `auth_sync_offline`
- `auth_sync_attention`
