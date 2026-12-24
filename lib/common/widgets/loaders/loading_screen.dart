import 'package:e_commerce/utils/constants/colors.dart';
import 'package:flutter/material.dart';

/// First screen of the app, until AuthenticationRepository redirects.
class LoadingScreen extends StatelessWidget {
  const LoadingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: UColors.primary,
      body: Center(child: CircularProgressIndicator(color: Colors.white)),
    );
  }
}
