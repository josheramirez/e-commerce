import 'package:e_commerce/common/layout/page_padding.dart';
import 'package:e_commerce/common/layout/grid_layout.dart';
import 'package:e_commerce/common/widgets/appBar/appbar.dart';
import 'package:e_commerce/common/widgets/empty_state/empty_state.dart';
import 'package:e_commerce/common/widgets/icons/circular_icons.dart';
import 'package:e_commerce/common/widgets/products/product_cards/product_card_vertical.dart';
import 'package:e_commerce/common/widgets/shimmer/vertical_product_shimmer.dart';
import 'package:e_commerce/features/shop/controllers/product/favorites_controller.dart';
import 'package:e_commerce/features/shop/controllers/product/product_controller.dart';
import 'package:e_commerce/features/shop/screens/home/home.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

class WishlistScreen extends StatelessWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = FavoritesController.instance;

    return Scaffold(
      appBar: UAppBar(
        maxWidth: USizes.pageWidth,
        title: Text('Favoritos', style: Theme.of(context).textTheme.headlineMedium),
        actions: [
          // UCircularIcon(icon: Iconsax.add_copy, onPressed: () => Get.to(HomeScreen())),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          Obx(
            () => FutureBuilder(
              future: controller.getFavoriteProducts(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SliverPagePadding(
                    padding: EdgeInsets.all(USizes.defaultSpace),
                    sliver: SliverToBoxAdapter(child: VerticalProductShimmer(itemCount: 6)),
                  );
                }
                if (snapshot.hasError) {
                  return const SliverToBoxAdapter(child: Center(child: Text('Hubo un error.')));
                }

                final products = snapshot.data ?? [];
                if (products.isEmpty) {
                  return const SliverFillRemaining(hasScrollBody: false, child: EmptyState());
                }

                return SliverPagePadding(
                  padding: const EdgeInsets.all(USizes.defaultSpace),
                  sliver: SliverGridLayout(
                    itemCount: products.length,
                    itemBuilder: (_, index) => ProductCardVertical(product: products[index]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
