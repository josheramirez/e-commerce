import 'dart:math';

import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:flutter/material.dart';

/// True in the window of a computer, where the screens are arranged side by side
bool isWideScreen(BuildContext context) => MediaQuery.sizeOf(context).width >= USizes.wideScreen;

/// A [Padding] that also limits the width of the content and centers it on wide windows.
/// On phones it is the same as [Padding].
class PagePadding extends StatelessWidget {
  const PagePadding({
    super.key,
    this.padding = EdgeInsets.zero,
    this.maxWidth = USizes.contentWidth,
    required this.child,
  });

  final EdgeInsetsGeometry padding;
  final double maxWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      heightFactor: 1, // As tall as the content
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Same as [PagePadding] for a [CustomScrollView]
class SliverPagePadding extends StatelessWidget {
  const SliverPagePadding({
    super.key,
    this.padding = EdgeInsets.zero,
    this.maxWidth = USizes.pageWidth,
    required this.sliver,
  });

  final EdgeInsets padding;
  final double maxWidth;
  final Widget sliver;

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(
      builder: (_, constraints) {
        final side = max(0.0, (constraints.crossAxisExtent - maxWidth) / 2);
        return SliverPadding(
          padding: padding + EdgeInsets.symmetric(horizontal: side),
          sliver: sliver,
        );
      },
    );
  }
}
