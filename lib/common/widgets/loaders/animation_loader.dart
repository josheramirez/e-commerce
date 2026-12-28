import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart' deferred as lottie;

// A widget for displaying an animated loading indicator with optional text and action button
class AnimationLoaderWidget extends StatelessWidget {

  // Default contructor fot the AnimationLoaderWidget

  const AnimationLoaderWidget({
    super.key,
    required this.text,
    required this.animation,
    this.side,
    this.showAction = false,
    this.actionText,
    this.onActionPressed,
  });

  final String text;
  final String animation;

  /// 80% of the width of the screen by default
  final double? side;
  final bool showAction;
  final String? actionText;
  final VoidCallback? onActionPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _Animation(asset: animation, side: side ?? MediaQuery.of(context).size.width * 0.8),
          SizedBox(height: USizes.defaultSpace),
          Text(text, style: Theme.of(context).textTheme.bodyMedium, textAlign: TextAlign.center),
          SizedBox(height: USizes.defaultSpace),
          
          showAction
            ? SizedBox(
              width: 250, 
              child: OutlinedButton(
                  onPressed: onActionPressed,
                  style: OutlinedButton.styleFrom(backgroundColor: UColors.dark),
                  child: Text(
                    actionText!,
                    style: Theme.of(context).textTheme.bodyMedium!.apply(color: UColors.light),
                  ),
                ),
              )
            : SizedBox(),
        ],
      ),
    );
  }
}

/// Lottie (.json) or animated image. On the web, the Lottie library is only downloaded
/// the first time it is needed, so it doesn't delay the start of the app.
class _Animation extends StatefulWidget {
  const _Animation({required this.asset, required this.side});

  final String asset;
  final double side;

  @override
  State<_Animation> createState() => _AnimationState();
}

class _AnimationState extends State<_Animation> {
  late final bool isLottie = widget.asset.endsWith('.json');
  late final Future<void>? library = isLottie ? lottie.loadLibrary() : null;

  @override
  Widget build(BuildContext context) {
    if (!isLottie) return Image.asset(widget.asset, width: widget.side);

    return FutureBuilder(
      future: library,
      builder: (_, snapshot) => snapshot.connectionState == ConnectionState.done && !snapshot.hasError
          ? lottie.Lottie.asset(widget.asset, width: widget.side)
          : SizedBox.square(dimension: widget.side),
    );
  }
}
