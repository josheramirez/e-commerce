import 'package:intl/intl.dart';

class Formatter {

  /// Chilean pesos: $12.990
  static String clp(num value) => '\$${NumberFormat.decimalPattern('es_CL').format(value.round())}';

  static String formatPhoneNumber(String phoneNumber){
    if (phoneNumber.length == 10) {
      return '(${phoneNumber.substring(0, 3)}) ${phoneNumber.substring(3, 6)} ${phoneNumber.substring(6)}';
    }else if (phoneNumber.length == 11){
      return '(${phoneNumber.substring(0, 4)}) ${phoneNumber.substring(4, 7)} ${phoneNumber.substring(7)}';
    }
    return phoneNumber;
  }
}