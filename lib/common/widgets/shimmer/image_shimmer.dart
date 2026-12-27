import 'package:e_commerce/common/widgets/shimmer/shimmer_effect.dart';
import 'package:flutter/material.dart';

/// For the frameBuilder of an [Image]: shows a shimmer until the image is loaded.
/// Without a size it fills the space of its parent, so that space must have a limit.
ImageFrameBuilder imageShimmer({
  double width = double.infinity,
  double height = double.infinity,
  double radius = 8,
}) =>
    (_, child, frame, loadedNow) => loadedNow || frame != null
        ? child
        : ShimmerEffect(width: width, height: height, radius: radius);

/// For the errorBuilder of an [Image]. Without it, a photo that fails would shimmer forever.
Widget imageError(BuildContext context, Object error, StackTrace? stackTrace) => const Center(
  heightFactor: 1,
  child: FittedBox(
    fit: BoxFit.scaleDown,
    child: Icon(Icons.image_not_supported_outlined, color: Colors.grey),
  ),
);
