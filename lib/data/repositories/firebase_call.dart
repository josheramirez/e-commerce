import 'package:e_commerce/utils/exceptions/firebase_exceptions.dart';
import 'package:e_commerce/utils/exceptions/platform_exceptions.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Runs a call to Firebase and turns its errors into messages for the user.
Future<T> firebaseCall<T>(Future<T> Function() call) async {
  try {
    return await call();
  } on FirebaseException catch (e) {
    debugPrint('Firebase: ${e.plugin}/${e.code}');
    throw UFirebaseException(e.code).message;
  } on PlatformException catch (e) {
    throw UPlatformException(e.code).message;
  } catch (e) {
    debugPrint('Firebase: $e');
    throw 'Algo salió mal. Inténtalo de nuevo';
  }
}

/// Keeps the result of a download in memory, so the screens share it instead of asking Firebase again.
class CachedCall<T> {
  CachedCall(this._load, {this.maxAge = const Duration(minutes: 10)});

  final Future<T> Function() _load;
  final Duration maxAge;

  Future<T>? _result;
  DateTime _time = DateTime(0);

  /// The next call downloads it again
  void clear() => _result = null;

  Future<T> call() {
    final now = DateTime.now();
    if (_result != null && now.difference(_time) < maxAge) return _result!;

    _time = now;
    final result = _load();
    _result = result;
    // An error is not kept, so the next call tries again
    result.then<void>((_) {}, onError: (_) {
      if (identical(_result, result)) _result = null;
    });
    return result;
  }
}
