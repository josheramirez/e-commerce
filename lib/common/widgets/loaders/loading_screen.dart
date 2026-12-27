import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/constants/images.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// First screen of the app, until AuthenticationRepository redirects.
/// Looks like the native splash (flutter_native_splash in pubspec.yaml), so the change isn't noticed.
class LoadingScreen extends StatelessWidget {
  const LoadingScreen({super.key});

  /// On the web, the picture that index.html has already downloaded for the splash
  static ImageProvider _logo(BuildContext context, bool dark) {
    if (!kIsWeb) return const AssetImage(Images.logoAppWhite);
    final density = MediaQuery.devicePixelRatioOf(context).ceil().clamp(1, 4);
    return NetworkImage('splash/img/${dark ? 'dark' : 'light'}-${density}x.png');
  }

  @override
  Widget build(BuildContext context) {
    // The native splash follows the theme of the phone, like the app
    final dark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    return Scaffold(
      backgroundColor: dark ? const Color(0xFF272727) : Colors.white,
      body: Stack(
        children: [
          Center(child: Image(image: _logo(context, dark), width: 300, height: 300)),
          const Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.only(bottom: 48),
              child: CircularProgressIndicator(color: UColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}
