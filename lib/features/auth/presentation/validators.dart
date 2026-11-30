/// Client-side checks mirroring the backend rules
/// (backend/lib/core/utils/request_helpers.dart). The server stays the
/// authority; these only give faster feedback.
abstract final class AuthValidators {
  static final _email = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  static bool isValidEmail(String value) => _email.hasMatch(value.trim());

  static bool isStrongPassword(String value) {
    return value.length >= 8 &&
        RegExp('[A-Z]').hasMatch(value) &&
        RegExp('[a-z]').hasMatch(value) &&
        RegExp('[0-9]').hasMatch(value);
  }
}
