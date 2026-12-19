class AuthValidators {
  const AuthValidators._();

  static bool isEmail(String value) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value.trim());
  }

  static bool isMobile(String value) {
    return RegExp(r'^\d{7,12}$').hasMatch(value.trim());
  }

  static bool hasMinLength(String value) => value.length >= 8;
  static bool hasLetter(String value) => RegExp(r'[A-Za-z]').hasMatch(value);
  static bool hasNumber(String value) => RegExp(r'\d').hasMatch(value);

  static bool isStrongPassword(String value) {
    return hasMinLength(value) && hasLetter(value) && hasNumber(value);
  }
}
