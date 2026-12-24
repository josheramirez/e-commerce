import 'dart:math';

import 'package:e_commerce/common/images/sized_image.dart';
import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:flutter/material.dart';

class RoundedImage extends StatelessWidget {
  const RoundedImage({
    super.key, 
    this.width, 
    this.height, 
    required this.imageUrl, 
    this.applyImageRadius = true, 
    this.border, 
    this.backgroundColor = Colors.transparent, 
    this.fit = BoxFit.cover, 
    this.padding, 
    this.onPressed, 
    this.borderRadius = USizes.md, 
  });

  final double? width, height;
  final String imageUrl;
  final bool applyImageRadius;
  final BoxBorder? border;
  final Color backgroundColor;
  final BoxFit? fit;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onPressed;
  final double borderRadius;

  double _decodeSide(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    // Without a width the image is inside a grid card, about half the screen on phones
    final shownWidth = width == null ? min(screenWidth / 2, 320.0) : min(width!, screenWidth);
    final side = max(shownWidth, height ?? 0.0);
    // "cover" crops the image, so it needs some extra pixels to stay sharp
    return fit == BoxFit.cover ? side * 1.5 : side;
  }


  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: onPressed == null ? MouseCursor.defer : SystemMouseCursors.click,
      child: GestureDetector(
      onTap: onPressed,
      child: Container(
        width: width,
        height: height,
        padding: padding,
      
        decoration: BoxDecoration(
          border: border, 
          color: backgroundColor, 
          borderRadius: BorderRadius.circular(borderRadius)
        ),
        child: ClipRRect(
          borderRadius: applyImageRadius? BorderRadius.circular(borderRadius) : BorderRadius.zero,
          child: Image(
            image: sizedImage(
              context,
              appImage(imageUrl),
              _decodeSide(context),
            ),
            fit: fit,
            // Soft background while the photo is downloaded
            frameBuilder: (_, child, frame, loadedNow) => loadedNow || frame != null
                ? child
                : const SizedBox.expand(child: ColoredBox(color: Color(0x11888888))),
            errorBuilder: (_, _, _) => const Center(child: Icon(Icons.image_not_supported_outlined, color: Colors.grey)),
          ),
        ),
      ),
    ));
  }
}
