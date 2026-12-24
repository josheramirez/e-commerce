import 'package:flutter/widgets.dart';

/// Decodes [provider] at the size it is shown instead of its original size.
///
/// A 2000x2000 photo uses 16 MB of memory, even when shown as a small thumbnail.
/// [side] is the longest side of the image on screen, in logical pixels.
ImageProvider sizedImage(BuildContext context, ImageProvider provider, double side) {
  final pixels = (side * MediaQuery.devicePixelRatioOf(context)).ceil();
  return ResizeImage(provider, width: pixels, height: pixels, policy: ResizeImagePolicy.fit);
}
