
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
    
    return Scaffold(
      body: Obx(() => controller.screens[controller.selectedIndex.value]),
      bottomNavigationBar: Obx(
        () => NavigationBar(
          elevation: 0,
          backgroundColor: dark? UColors.dark : UColors.light,
          selectedIndex: controller.selectedIndex.value,
          onDestinationSelected: (index) {
            controller.selectedIndex.value = index;
          },
          destinations: [
            const NavigationDestination(
              icon: Icon(Iconsax.home),
              label: 'Inicio',
            ),
            const NavigationDestination(
              icon: Icon(Iconsax.shop),
              label: 'Tienda',
            ),
            const NavigationDestination(
              icon: Icon(Iconsax.heart), 
              label: 'Favoritos'
            ),
            // const NavigationDestination(
            //   icon: Icon(Iconsax.user),
            //   label: 'Products',
            // ),
            // const NavigationDestination(icon: Icon(Iconsax.user), label: 'Comments'),
            const NavigationDestination(
              icon: Icon(Iconsax.user),
              label: 'Cuenta',
            ),
          ],
        ),
      ),
    );
  }
}

class NavigationController extends GetxController {
  static NavigationController get instance => Get.find();

  RxInt selectedIndex = 0.obs;

  // Tienda is the second screen of the menu
  void openStore() => selectedIndex.value = 1;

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
