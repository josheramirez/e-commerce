import 'package:e_commerce/bindings/general_bindings.dart';
import 'package:e_commerce/common/layout/system_buttons_area.dart';
import 'package:e_commerce/common/widgets/loaders/loading_screen.dart';
import 'package:e_commerce/routes/app_routes.dart';
import 'package:e_commerce/utils/theme/theme.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

// class MyApp extends StatelessWidget {
//   const MyApp({super.key});

//   @override
//   Widget build(BuildContext context) {

//     return GetMaterialApp(
//       debugShowCheckedModeBanner: false,
//       themeMode: ThemeMode.system,
//       theme: UAppTheme.lightTheme,
//       darkTheme: UAppTheme.darkTheme,

//       getPages: UAppRoutes.screens,

//       initialBinding: UBindings(),
//       home: LoadingScreen()
//     );
//   }
// }

class App extends StatelessWidget {
  const App({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    // return GetMaterialApp(
    //   debugShowCheckedModeBanner: false,
    //   theme: ThemeData(
    //     useMaterial3: true,
    //   ),
    //   home: NavigationMenu()
    // );

    return GetMaterialApp(
      title: 'La Copiachina', // Name of the browser tab
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.system,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      initialBinding: GeneralBindings(),
      getPages: AppRoutes.pages,
      builder: (_, child) => SystemButtonsArea(child: child!),
      home: const LoadingScreen(),
    );
  }
}
