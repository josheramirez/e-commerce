import 'package:e_commerce/common/widgets/shimmer/image_shimmer.dart';
import 'package:e_commerce/common/layout/page_padding.dart';
import 'package:e_commerce/common/images/sized_image.dart';
import 'package:e_commerce/utils/constants/images.dart';
import 'package:e_commerce/utils/constants/sizes.dart';

import 'package:e_commerce/common/layout/lazy_indexed_stack.dart';
import 'package:e_commerce/features/personalization/screens/settings/settings.dart';

import 'package:e_commerce/features/shop/screens/store/store.dart';
import 'package:e_commerce/features/shop/screens/wishlist/wishlist.dart';
import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/features/shop/screens/home/home.dart';
import 'package:e_commerce/utils/helpers/helper_functions.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

class NavigationMenu extends StatelessWidget {
  const NavigationMenu({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(NavigationController());
    final dark = HelperFunctions.isDarkMode(context);
    
    final wide = isWideScreen(context);

    return Scaffold(
      body: Row(
        children: [
          // On computers, the menu is at the side
          if (wide)
            Obx(
              () => NavigationRail(
                extended: MediaQuery.sizeOf(context).width >= 1200,
                minExtendedWidth: 190,
                backgroundColor: dark ? UColors.dark : UColors.light,
                leading: Padding(
                  padding: const EdgeInsets.symmetric(vertical: USizes.sm),
                  child: Image(
                    width: 64,
                    frameBuilder: imageShimmer(width: 64, height: 64),
                    image: sizedImage(context, const AssetImage(Images.iconForeground), 64),
                  ),
                ),
                selectedIndex: controller.selectedIndex.value,
                onDestinationSelected: (index) => controller.selectedIndex.value = index,
                destinations: [
                  for (final (icon, label) in _items) NavigationRailDestination(icon: Icon(icon), label: Text(label)),
                ],
              ),
            ),
          Expanded(
            key: const ValueKey('screens'), // Keeps the screens when the window changes its size
            child: Obx(
              () => LazyIndexedStack(index: controller.selectedIndex.value, children: controller.screens),
            ),
          ),
        ],
      ),
      bottomNavigationBar: wide
          ? null
          : Obx(
              () => NavigationBar(
                elevation: 0,
                backgroundColor: dark ? UColors.dark : UColors.light,
                selectedIndex: controller.selectedIndex.value,
                onDestinationSelected: (index) => controller.selectedIndex.value = index,
                destinations: [
                  for (final (icon, label) in _items) NavigationDestination(icon: Icon(icon), label: label),
                ],
              ),
            ),
    );
  }

  static const _items = [
    (Iconsax.home, 'Inicio'),
    (Iconsax.shop, 'Tienda'),
    (Iconsax.heart, 'Favoritos'),
    (Iconsax.user, 'Cuenta'),
  ];
}

class NavigationController extends GetxController {
  RxInt selectedIndex = 0.obs;

  List<Widget> screens = [
    HomeScreen(),
    StoreScreen(),
    // ProductMarketScreen(),
    WishlistScreen(),
    // CommentScreen(product: ProductMarketModel(
    //   id: '1',
    //   image: Images.productMarket1,
    //   name: 'arroz grado 2',
    //   quantity: '1 Kg',
    //   price: 900,
    //   store: DummyData.stores[0],
    //   updateDate: DateTime.now(),
    //   post: PostModel(
    //     id: '01',
    //     user: UserModel(
    //       id: '222',
    //       firstName: 'joshe',
    //       lastName: 'ramirez',
    //       username: 'el_Pulento',
    //       email: 'joselo@gmail.com',
    //       phoneNumber: '123123123',
    //       profilePicture: '',
    //     ),
    //     productId: '1',
    //     price: 300,
    //     store: DummyData.stores[0],
    //     comment: '222',
    //     negativeFeedback: 234,
    //     positiveFeedback: 1122
    //   )
    // ),)
    SettingsScreen(),
  ];
}
