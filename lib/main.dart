import 'package:e_commerce/app.dart';
import 'package:e_commerce/data/repositories/authentication/authentication_repository.dart';
import 'package:e_commerce/firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:intl/date_symbol_data_local.dart';


Future<void> main() async {
  // Add Widgets Binding
  final WidgetsBinding widgetsBinding =
      WidgetsFlutterBinding.ensureInitialized();

  // Await Native Splash
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  // These don't depend on each other, so they run at the same time
  await Future.wait([
    // Inicializa el soporte para formatos locales
    initializeDateFormatting('es_ES', null),
    // Init Local Storage
    GetStorage.init(),
    // Initialize Firebase
    Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform),
  ]);

  Get.put(AuthenticationRepository());

  // Initialize Authentication

  // await Firebase.initializeApp(
  //   options: defaultTargetPlatform == TargetPlatform.linux
  //       ? DefaultFirebaseOptions
  //             .web // Fallback to web config on Linux
  //       : DefaultFirebaseOptions.currentPlatform,
  // );

  runApp(const App());
}
