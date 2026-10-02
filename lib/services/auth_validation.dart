/// Shared UI/service validation. Passwords deliberately keep every character.
class AuthValidation {
  static String normalizeEmail(String value) => value.trim().toLowerCase();
  static String? name(String? value) =>
      (value ?? '').trim().length < 2 ? 'Enter your full name.' : null;
  static String? email(String? value) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch((value ?? '').trim())
      ? null
      : 'Enter a valid email address.';
  static String? password(String? value) =>
      (value ?? '').length < 8 ? 'Use at least 8 characters.' : null;
  static String? confirmation(String? value, String password) =>
      value != password || (value ?? '').isEmpty
      ? 'Passwords must match.'
      : null;
}
