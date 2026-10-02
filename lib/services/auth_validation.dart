import 'auth_copy.dart';

/// Shared UI/service validation. Passwords deliberately keep every character.
class AuthValidation {
  static String normalizeEmail(String value) => value.trim().toLowerCase();
  static String? name(String? value) =>
      (value ?? '').trim().length < 2 ? authText('auth_validate_name') : null;
  static String? email(String? value) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch((value ?? '').trim())
      ? null
      : authText('auth_validate_email');
  static String? password(String? value) =>
      (value ?? '').length < 8 ? authText('auth_validate_password') : null;
  static String? resetEmail(String? value) => (value ?? '').trim().isEmpty
      ? authText('auth_validate_email_required')
      : email(value);
  static String? currentPassword(String? value) =>
      (value ?? '').isEmpty ? authText('auth_validate_current') : null;
  static String? confirmation(String? value, String password) =>
      value != password || (value ?? '').isEmpty
      ? authText('auth_validate_match')
      : null;
}
