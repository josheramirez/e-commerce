import 'package:e_commerce/common/widgets/icons/circular_icons.dart';
import 'package:e_commerce/features/shop/controllers/product/favorites_controller.dart';
import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/helpers/helper_functions.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

class FavoriteIcon extends StatelessWidget {
  const FavoriteIcon({super.key, required this.productId, this.small = false});

  final String productId;

  /// For the product cards: a 32px circle that still can be tapped in 48px
  final bool small;

  @override
  Widget build(BuildContext context) {
    final dark = HelperFunctions.isDarkMode(context);
    final controller = Get.put(FavoritesController());
    return Obx(() {
      final favorite = controller.isFavorite(productId);
      final icon = favorite ? Iconsax.heart : Iconsax.heart_copy;
      final color = favorite ? Colors.red : (dark ? Colors.white : Colors.grey);
      void toggle() => controller.toggleFavoriteProduct(productId);

      if (!small) return UCircularIcon(icon: icon, color: color, onPressed: toggle);

      return Semantics(
        button: true,
        label: 'Favorito',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: toggle,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(color: dark ? UColors.dark : UColors.white, shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 18),
            ),
          ),
        ),
      );
    });
  }
}
