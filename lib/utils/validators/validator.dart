class Validator {
  /// Empty Text Validation
  static String? validateEmptyText(String? fieldName, String? value) {
    if (value == null || value.isEmpty) {
      return 'Completa el campo $fieldName';
    }
    return null;
  }

  /// Email Validation
  static String? validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Ingresa tu correo';
    }

    // Regular expression for email validation
    final emailRegExp = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');

    if (!emailRegExp.hasMatch(value)) {
      return 'El correo no es válido';
    }

    return null;
  }

  /// Password Validation
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Ingresa tu contraseña';
    }

    // Check for minimum password length
    if (value.length < 6) {
      return 'La contraseña debe tener al menos 6 caracteres';
    }

    // Check for uppercase letters
    if (!value.contains(RegExp(r'[A-Z]'))) {
      return 'La contraseña debe tener una letra mayúscula';
    }

    // Check for numbers
    if (!value.contains(RegExp(r'[0-9]'))) {
      return 'La contraseña debe tener un número';
    }

    // Check for special characters
    if (!value.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) {
      return 'La contraseña debe tener un símbolo, como ! o #';
    }

    return null;
  }

  /// Phone Number Validation: 9 digits in Chile, or an international number like +56 9 1234 5678
  static String? validatePhoneNumber(String? value) {
    final phone = (value ?? '').replaceAll(RegExp(r'[\s\-().]'), '');
    if (phone.isEmpty) return 'Ingresa tu teléfono';
    if (!RegExp(r'^(\d{9,15}|\+\d{8,15})$').hasMatch(phone)) return 'Teléfono no válido. Ej: 912345678';
    return null;
  }

  /// Required field, with the whole message to show
  static String? required(String? value, String message) => (value ?? '').trim().isEmpty ? message : null;

  // Add more custom validators as needed for your specific requirements.
}
