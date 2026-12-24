/// Custom exception class to handle various format-related errors.
class UFormatException implements Exception {
  /// The associated error message.
  final String message;

  /// Default constructor with a generic error message.
  const UFormatException([this.message = 'Revisa los datos ingresados.']);

  /// Create a format exception from a specific error message.
  factory UFormatException.fromMessage(String message) {
    return UFormatException(message);
  }

  /// Get the corresponding error message.
  String get formattedMessage => message;

  /// Create a format exception from a specific error code.
  factory UFormatException.fromCode(String code) {
    switch (code) {
      case 'invalid-email-format':
        return const UFormatException('El correo no es válido.');
      case 'invalid-phone-number-format':
        return const UFormatException('El teléfono no es válido.');
      case 'invalid-date-format':
        return const UFormatException('La fecha no es válida.');
      case 'invalid-url-format':
        return const UFormatException('El enlace no es válido.');
      case 'invalid-credit-card-format':
        return const UFormatException('La tarjeta no es válida.');
      case 'invalid-numeric-format':
        return const UFormatException('Ingresa un número válido.');
    // Add more cases as needed...
      default:
        return const UFormatException();
    }
  }
}