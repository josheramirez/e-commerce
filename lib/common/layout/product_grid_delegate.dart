import 'dart:math';

import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:flutter/rendering.dart';

/// Grid for product cards: a square photo with the title, brand and price below.
/// Two columns on phones and more on wide screens.
class ProductGridDelegate extends SliverGridDelegate {
  const ProductGridDelegate({this.itemHeight});

  /// Without it, the items are as tall as a product card
  final double? itemHeight;

  /// Height of the card below the photo
  static const double infoHeight = 122;
  static const double minCardWidth = 200;

  @override
  SliverGridLayout getLayout(SliverConstraints constraints) {
    const spacing = USizes.gridViewSpacing;
    final width = constraints.crossAxisExtent;
    final columns = max(2, (width + spacing) ~/ (minCardWidth + spacing));
    final cardWidth = max(0.0, (width - spacing * (columns - 1)) / columns);

    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: columns,
      mainAxisSpacing: spacing,
      crossAxisSpacing: spacing,
      mainAxisExtent: itemHeight ?? cardWidth + infoHeight,
    ).getLayout(constraints);
  }

  @override
  bool shouldRelayout(ProductGridDelegate oldDelegate) => oldDelegate.itemHeight != itemHeight;
}
