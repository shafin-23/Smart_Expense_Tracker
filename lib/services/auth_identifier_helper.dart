/// Normalizes and validates Email OR Phone Number identifiers for unified
/// password-based authentication in Firebase Auth.
class AuthIdentifierHelper {
  AuthIdentifierHelper._();

  static const String _phoneDomain = 'phone.smartexpense.app';

  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$',
  );

  static bool isEmail(String input) {
    return _emailRegex.hasMatch(input.trim());
  }

  static bool isPhone(String input) {
    final trimmed = input.trim();
    if (trimmed.contains('@')) return false;
    final cleaned = trimmed.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    return RegExp(r'^\+?\d{8,15}$').hasMatch(cleaned);
  }

  /// Normalizes a phone number into a consistent E.164-like string so users
  /// entering `01712345678` or `+8801712345678` resolve to the same account.
  static String normalizePhone(String input) {
    var cleaned = input.trim().replaceAll(RegExp(r'[\s\-\(\)]'), '');
    if (cleaned.startsWith('00')) {
      cleaned = '+${cleaned.substring(2)}';
    }
    // Common Bangladesh 11-digit local mobile format (01XXXXXXXXX -> +8801XXXXXXXXX)
    if (RegExp(r'^01\d{9}$').hasMatch(cleaned)) {
      return '+88$cleaned';
    }
    if (!cleaned.startsWith('+')) {
      return '+$cleaned';
    }
    return cleaned;
  }

  /// Converts either a real email or a phone number into the email string
  /// accepted by Firebase Auth's Email/Password provider.
  static String toAuthEmail(String input) {
    final trimmed = input.trim();
    if (isEmail(trimmed)) {
      return trimmed.toLowerCase();
    }
    if (isPhone(trimmed)) {
      final normalized = normalizePhone(trimmed);
      final digits = normalized.replaceAll(RegExp(r'\D'), '');
      return 'p_$digits@$_phoneDomain';
    }
    throw const FormatException(
      'Enter a valid email address or phone number.',
    );
  }

  static bool isSyntheticPhoneEmail(String? email) {
    if (email == null) return false;
    return email.toLowerCase().endsWith('@$_phoneDomain');
  }

  static String? extractPhoneFromSyntheticEmail(String? email) {
    if (!isSyntheticPhoneEmail(email)) return null;
    final localPart = email!.split('@').first;
    if (!localPart.startsWith('p_')) return null;
    return '+${localPart.substring(2)}';
  }

  static String? validateIdentifier(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Please enter your email or phone number';
    }
    if (!isEmail(trimmed) && !isPhone(trimmed)) {
      return 'Enter a valid email (you@mail.com) or phone (+8801XXXXXXXXX)';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your password';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }
}
