import 'package:e_commerce/common/images/sized_image.dart';
import 'package:e_commerce/features/shop/controllers/category_controller.dart';
import 'package:e_commerce/features/shop/controllers/store_controller.dart';
import 'package:e_commerce/features/shop/models/category_model.dart';
import 'package:e_commerce/navigation_menu.dart';
import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Category shortcuts: each one opens Tienda showing only that category.
class HomeCategories extends StatelessWidget {
  const HomeCategories({super.key});

  void openInStore(CategoryModel category) {
    Get.put(StoreController())
      ..clearAll()
      ..selectCategory(category.id);
    NavigationController.instance.openStore();
  }

  @override
  Widget build(BuildContext context) {
    final categories = CategoryController.instance.featuredCategories;

    // On the web, lists can't be dragged with the mouse by default
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(
        scrollbars: false,
        dragDevices: PointerDeviceKind.values.toSet(),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: USizes.defaultSpace),
        child: Obx(
          () => Row(
            spacing: USizes.xs,
            children: [
              for (final category in categories)
                _CategoryShortcut(category: category, onTap: () => openInStore(category)),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryShortcut extends StatelessWidget {
  const _CategoryShortcut({required this.category, required this.onTap});

  static const double size = 56;

  final CategoryModel category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Icons need space around them, photos fill the circle
    final isIcon = category.image.startsWith('assets/icons/');

    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: size + 16, // Room for names like "Warhammer"
          child: Column(
            children: [
              Container(
                width: size,
                height: size,
                padding: EdgeInsets.all(isIcon ? 14 : 0),
                clipBehavior: Clip.antiAlias,
                decoration: const BoxDecoration(color: UColors.light, shape: BoxShape.circle),
                foregroundDecoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: UColors.grey),
                ),
                child: Image(
                  image: sizedImage(context, AssetImage(category.image), size),
                  fit: isIcon ? BoxFit.contain : BoxFit.cover,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                category.name,
                style: Theme.of(context).textTheme.labelLarge,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
