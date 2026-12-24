import 'package:e_commerce/common/layout/page_padding.dart';
import 'package:e_commerce/common/widgets/commmo_shapes/containers/rounded_image.dart';
import 'package:e_commerce/features/shop/controllers/product/product_controller.dart';
import 'package:e_commerce/features/shop/screens/product_details/product_detail.dart';
import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Horizontal carousel with the latest products, for the Inicio header.
class LatestProducts extends StatelessWidget {
  const LatestProducts({super.key});

  static const double cardSize = 50;
  static const double spacing = USizes.sm;
  static const int visibleCards = 4;
  static const int visibleCardsWide = 10; // Computers

  @override
  Widget build(BuildContext context) {
    final controller = ProductController.intance;

    final cards = isWideScreen(context) ? visibleCardsWide : visibleCards;

    return SizedBox(
      width: cardSize * cards + spacing * (cards - 1),
      height: cardSize,
      // On the web, lists can't be dragged with the mouse by default
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(
          scrollbars: false,
          dragDevices: PointerDeviceKind.values.toSet(),
        ),
        child: Obx(
          () => ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: controller.latestProducts.length,
            separatorBuilder: (_, _) => const SizedBox(width: spacing),
            itemBuilder: (_, index) {
              final product = controller.latestProducts[index];
              return Tooltip(
                message: product.title,
                child: RoundedImage(
                  width: cardSize,
                  height: cardSize,
                  borderRadius: USizes.borderRadiusLg,
                  backgroundColor: UColors.white,
                  imageUrl: product.thumbnail,
                  onPressed: () => Get.to(() => ProductDetailScreen(product: product)),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
