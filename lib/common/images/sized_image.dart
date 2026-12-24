import 'package:cached_network_image_platform_interface/cached_network_image_platform_interface.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Image from the internet (Firebase) or from the files of the app, depending on its path.
ImageProvider appImage(String path) => path.startsWith('http')
    // HttpGet lets the web decode the photo at the size it is shown
    ? CachedNetworkImageProvider(path, imageRenderMethodForWeb: ImageRenderMethodForWeb.HttpGet)
    : AssetImage(path);

/// Decodes [provider] at the size it is shown instead of its original size.
///
/// A 2000x2000 photo uses 16 MB of memory, even when shown as a small thumbnail.
/// [side] is the longest side of the image on screen, in logical pixels.
ImageProvider sizedImage(BuildContext context, ImageProvider provider, double side) {
  final pixels = (side * MediaQuery.devicePixelRatioOf(context)).ceil();
  return ResizeImage(provider, width: pixels, height: pixels, policy: ResizeImagePolicy.fit);
}
