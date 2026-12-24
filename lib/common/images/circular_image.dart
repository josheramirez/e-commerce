import 'dart:math';

import 'package:e_commerce/common/images/sized_image.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:e_commerce/common/widgets/shimmer/shimmer_effect.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:e_commerce/utils/helpers/helper_functions.dart';
import 'package:flutter/material.dart';

class CircularImage extends StatelessWidget {
  const CircularImage({
    super.key,
    this.fit = BoxFit.contain,
    required this.image,
    this.isNetworkImage = false,
    this.overlayColor,
    this.backgroundColor,
    this.width = 56,
    this.height = 56,
    this.padding = USizes.sm,
  });

  final BoxFit? fit;
  final String image;
  final bool isNetworkImage;
  final Color? overlayColor;
  final Color? backgroundColor;
  final double width, height, padding;

  @override
  Widget build(BuildContext context) {
     final dark = HelperFunctions.isDarkMode(context);
    return Container(
      width: width,
      height: height,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(100),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(100),
        child: Center(
          child: 
          Container(
            width: 200,
            height: 100,
            decoration: BoxDecoration(
              color: dark?Colors.white:Colors.transparent,
              borderRadius: BorderRadius.circular(16.0), // Add your radius here
            ),
            child: 
              isNetworkImage ?
              CachedNetworkImage(
                fit: fit,
                color: overlayColor,
                imageUrl: image,
                progressIndicatorBuilder: (context, url, downloadProgress) => ShimmerEffect(width: 55, height: 55),
                errorWidget: (context, url, error) => Icon(Icons.error),
              )
              :
              Image(
                fit: fit,
                image: sizedImage(context, AssetImage(image), max(width, height) * 1.5),
                color: overlayColor,
              ),
          )

        ),
      ),
    );
  }
}
