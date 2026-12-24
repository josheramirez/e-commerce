import 'package:e_commerce/utils/constants/colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Keeps the whole app (screens, bottom sheets and dialogs) out of the buttons of the phone.
/// Android 15 and later draw the app behind them. The keyboard and the top are left to each screen.
class SystemButtonsArea extends StatelessWidget {
  const SystemButtonsArea({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final color = dark ? UColors.dark : UColors.light; // The one of the main menu, which is just above
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        systemNavigationBarColor: color,
        systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      ),
      child: ColoredBox(
        color: color,
        child: SafeArea(top: false, child: child),
      ),
    );
  }
}
