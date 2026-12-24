import 'package:e_commerce/common/layout/page_padding.dart';
import 'package:e_commerce/common/images/circular_image.dart';
import 'package:e_commerce/common/layout/grid_layout.dart';
import 'package:e_commerce/common/widgets/appBar/appbar.dart';
import 'package:e_commerce/common/widgets/commmo_shapes/containers/rounded_container.dart';
import 'package:e_commerce/common/widgets/empty_state/empty_state.dart';
import 'package:e_commerce/common/widgets/products/cart/cart_counter_icon.dart';
import 'package:e_commerce/common/widgets/products/product_cards/brand_title_with_verifed_icon.dart';
import 'package:e_commerce/common/widgets/products/product_cards/product_card_vertical.dart';
import 'package:e_commerce/common/widgets/shimmer/vertical_product_shimmer.dart';
import 'package:e_commerce/features/shop/controllers/cart_controller.dart';
import 'package:e_commerce/features/shop/controllers/category_controller.dart';
import 'package:e_commerce/features/shop/controllers/product/product_controller.dart';
import 'package:e_commerce/features/shop/controllers/store_controller.dart';
import 'package:e_commerce/features/shop/models/brand_model.dart';
import 'package:e_commerce/features/shop/screens/store/widgets/store_chip.dart';
import 'package:e_commerce/features/shop/screens/store/widgets/store_filter_sheet.dart';
import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/constants/enums.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:e_commerce/utils/helpers/helper_functions.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

class StoreScreen extends StatelessWidget {
  const StoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = HelperFunctions.isDarkMode(context);

    // Needed by the product cards
    Get.put(ProductController());
    Get.put(CartController());
    final controller = Get.put(StoreController());

    return Scaffold(
      // [APP BAR]
      appBar: UAppBar(
        maxWidth: USizes.pageWidth,
        title: Text('Tienda', style: Theme.of(context).textTheme.headlineMedium),
        actions: [CardCounterIcon(iconColor: dark ? Colors.white : Colors.black)],
      ),

      // [BODY] Search and categories stay fixed, only the products scroll
      body: Column(
        children: [
          const _SearchRow(),
          const SizedBox(height: USizes.sm),
          // Lined up with the search on computers
          if (isWideScreen(context))
            const PagePadding(
              maxWidth: USizes.pageWidth,
              child: Align(alignment: Alignment.centerLeft, heightFactor: 1, child: _CategoryChips()),
            )
          else
            const _CategoryChips(),
          Expanded(
            child: CustomScrollView(
              controller: controller.scrollController,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: const [
                SliverToBoxAdapter(child: _ResultsBar()),
                _ProductsGrid(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchRow extends StatelessWidget {
  const _SearchRow();

  @override
  Widget build(BuildContext context) {
    final controller = StoreController.instance;

    return PagePadding(
      maxWidth: USizes.pageWidth,
      padding: const EdgeInsets.only(left: USizes.defaultSpace, right: USizes.defaultSpace / 2),
      child: Row(
        children: [
          Expanded(
            child: Obx(
              () => TextField(
                controller: controller.searchField,
                onChanged: controller.search,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'Buscar productos',
                  hintStyle: const TextStyle(color: UColors.darkGrey),
                  prefixIcon: const Icon(Iconsax.search_normal_1_copy),
                  suffixIcon: controller.searchText.value.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Borrar búsqueda',
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            controller.searchField.clear();
                            controller.search('');
                          },
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(width: USizes.xs),
          Obx(
            () => IconButton(
              tooltip: 'Filtros',
              onPressed: () {
                FocusScope.of(context).unfocus();
                StoreFilterSheet.show(context);
              },
              icon: Badge(
                isLabelVisible: controller.activeFilterCount > 0,
                label: Text('${controller.activeFilterCount}'),
                backgroundColor: UColors.primary,
                textColor: UColors.white,
                child: const Icon(Iconsax.setting_4_copy),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryChips extends StatelessWidget {
  const _CategoryChips();

  @override
  Widget build(BuildContext context) {
    final controller = StoreController.instance;

    return Obx(() {
      final categories = CategoryController.instance.featuredCategories;
      final selectedId = controller.selectedCategoryId.value;

      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: USizes.defaultSpace),
        child: Row(
          spacing: USizes.sm,
          children: [
            StoreChip(label: 'Todos', selected: selectedId.isEmpty, onTap: () => controller.selectCategory('')),
            for (final category in categories)
              StoreChip(
                label: category.name,
                selected: selectedId == category.id,
                onTap: () => controller.selectCategory(category.id),
              ),
          ],
        ),
      );
    });
  }
}

class _ResultsBar extends StatelessWidget {
  const _ResultsBar();

  @override
  Widget build(BuildContext context) {
    final controller = StoreController.instance;
    final textTheme = Theme.of(context).textTheme;

    return Obx(() {
      final count = controller.visibleProducts.length;

      return PagePadding(
        maxWidth: USizes.pageWidth,
        padding: const EdgeInsets.symmetric(horizontal: USizes.defaultSpace),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              controller.isLoading.value ? '' : '$count ${count == 1 ? 'producto' : 'productos'}',
              style: textTheme.bodyMedium,
            ),
            PopupMenuButton<StoreSort>(
              tooltip: 'Ordenar',
              initialValue: controller.sort.value,
              onSelected: controller.setSort,
              itemBuilder: (_) => [
                for (final option in StoreSort.values) PopupMenuItem(value: option, child: Text(option.label)),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: USizes.md),
                child: Row(
                  children: [
                    const Icon(Iconsax.sort_copy, size: USizes.iconSm),
                    const SizedBox(width: USizes.xs),
                    Text(controller.sort.value.label, style: textTheme.bodyMedium),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}

class _ProductsGrid extends StatelessWidget {
  const _ProductsGrid();

  @override
  Widget build(BuildContext context) {
    final controller = StoreController.instance;

    return Obx(() {
      if (controller.isLoading.value) {
        return const SliverPagePadding(
          padding: EdgeInsets.symmetric(horizontal: USizes.defaultSpace),
          sliver: SliverToBoxAdapter(child: VerticalProductShimmer()),
        );
      }

      final products = controller.visibleProducts.toList();
      if (products.isEmpty) {
        return SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            action: TextButton(onPressed: controller.clearAll, child: const Text('Limpiar filtros')),
          ),
        );
      }

      return SliverPagePadding(
        padding: const EdgeInsets.fromLTRB(USizes.defaultSpace, 0, USizes.defaultSpace, USizes.defaultSpace),
        sliver: SliverGridLayout(
          itemCount: products.length,
          itemBuilder: (_, index) => ProductCardVertical(product: products[index]),
        ),
      );
    });
  }
}

class BrandCard extends StatelessWidget {
  const BrandCard({
    super.key,
    required this.showBorder,
    this.onTap,
    required this.brand,
  });

  final bool showBorder;
  final void Function()? onTap;
  final BrandModel brand;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: URoundedContainer(
        padding: const EdgeInsets.only(left: 5),
        showBorder: showBorder,
        backgroundColor: Colors.transparent,
        child: Row(
          // mainAxisAlignment: MainAxisAlignment.center,
          children: [

            // [IMAGE]
            Flexible(
              child: CircularImage(
                padding: 5,
                height: 55,
                width: 55,
                image: brand.image,
                backgroundColor: Colors.white,
                // overlayColor: Colors.transparent,
              ),
            ),
            SizedBox(width: 7),

            // Text
            Expanded(
              child: Container(
                // color: Colors.amber,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BrandTitleWithVerifedIcon(
                      showIcon: false,
                      title: brand.name,
                      brandTextSize: TextSizes.large,
                    ),
                    Text(
                      '${brand.productsCount ?? 0} productos',
                      style: Theme.of(context).textTheme.labelMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
