import 'package:e_commerce/utils/exceptions/error_messages.dart';

class UFirebaseAuthException implements Exception {
  UFirebaseAuthException(this.code);

  final String code;

  String get message => errorMessage(code);
}
