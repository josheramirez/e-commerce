import 'package:e_commerce/utils/exceptions/error_messages.dart';

class UPlatformException implements Exception {
  UPlatformException(this.code);

  final String code;

  String get message => errorMessage(code);
}
