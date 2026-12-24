import 'package:e_commerce/features/shop/controllers/category_controller.dart';
import 'package:e_commerce/features/shop/controllers/store_controller.dart';
import 'package:e_commerce/features/shop/screens/store/widgets/store_chip.dart';
import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class StoreFilterSheet extends StatelessWidget {
  const StoreFilterSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const StoreFilterSheet(),
  );

  @override
  Widget build(BuildContext context) {
    final controller = StoreController.instance;
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(USizes.defaultSpace, 0, USizes.defaultSpace, USizes.md),
        child: Obx(
          () => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // [HEADER]
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Filtros', style: textTheme.headlineSmall),
                  TextButton(
                    onPressed: controller.activeFilterCount == 0 ? null : controller.clearSheetFilters,
                    child: const Text('Limpiar'),
                  ),
                ],
              ),

              // [OFFERS]
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Solo ofertas', style: textTheme.titleMedium),
                activeTrackColor: UColors.primary,
                activeThumbColor: UColors.white,
                value: controller.onlyOffers.value,
                onChanged: controller.setOnlyOffers,
              ),
              const SizedBox(height: USizes.sm),

              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // [CATEGORIES] One at a time, same selection as the chips on the screen
                      Text('Categorías', style: textTheme.titleMedium),
                      const SizedBox(height: USizes.sm),
                      Wrap(
                        spacing: USizes.sm,
                        children: [
                          for (final category in CategoryController.instance.featuredCategories)
                            StoreChip(
                              label: category.name,
                              selected: controller.selectedCategoryId.value == category.id,
                              onTap: () => controller.selectCategory(
                                controller.selectedCategoryId.value == category.id ? '' : category.id,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: USizes.md),

                      // [BRANDS]
                      Text('Marcas', style: textTheme.titleMedium),
                      const SizedBox(height: USizes.sm),
                      Wrap(
                        spacing: USizes.sm,
                        children: [
                          for (final brand in controller.brands)
                            StoreChip(
                              label: brand.name,
                              selected: controller.selectedBrandIds.contains(brand.id),
                              onTap: () => controller.toggleBrand(brand.id),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: USizes.md),

              // [RESULTS]
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text('Ver productos (${controller.visibleProducts.length})'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
