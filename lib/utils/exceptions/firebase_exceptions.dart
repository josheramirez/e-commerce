import 'package:e_commerce/utils/exceptions/error_messages.dart';

class UFirebaseException implements Exception {
  UFirebaseException(this.code);

  final String code;

  String get message => errorMessage(code);
}
