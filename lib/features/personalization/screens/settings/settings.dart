import 'package:e_commerce/features/authentication/screens/login/login.dart';
import 'package:e_commerce/common/layout/page_padding.dart';
import 'package:e_commerce/common/images/circular_image.dart';
import 'package:e_commerce/common/widgets/appBar/appbar.dart';
import 'package:e_commerce/common/widgets/commmo_shapes/containers/primary_header_container.dart';
import 'package:e_commerce/common/widgets/list_tiles/settings_menu_tile.dart';
import 'package:e_commerce/data/repositories/authentication/authentication_repository.dart';
import 'package:e_commerce/features/personalization/controllers/user_controller.dart';
import 'package:e_commerce/features/personalization/screens/address/address.dart';
import 'package:e_commerce/features/personalization/screens/profile/profile.dart';
import 'package:e_commerce/features/shop/screens/cart/cart.dart';
import 'package:e_commerce/features/shop/screens/home/home.dart';
import 'package:e_commerce/features/shop/screens/order/order.dart';
import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/constants/images.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:e_commerce/utils/constants/texts_spanish.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(UserController());
    final auth = AuthenticationRepository.instance;
    final guest = auth.isGuest;

    return Scaffold(
      // backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Header
            UPrimaryHeaderContainer(
              child: Column(
                children: [
                  UAppBar(
                    maxWidth: USizes.contentWidth,
                    title: Text(TextsSpanish.accountSectionName, style: Theme.of(context).textTheme.headlineMedium!.apply(color: UColors.white)),
                  ),

                  // User Profile Card
                  PagePadding(child: ListTile(
                    onTap: guest ? () => Get.to(() => const LoginScreen()) : null,
                    minTileHeight: USizes.headerContentHeight,
                    leading: 
                        Obx(() {
                          final networkImage = controller.user.value.profilePicture;
                          final image = networkImage.isNotEmpty ? networkImage : Images.user;
                          return CircularImage(image: image,  width: 50, height: 50, padding: 0, fit: BoxFit.cover);
                        }),
                    title: guest
                        ? Text('INICIA SESIÓN', style: Theme.of(context).textTheme.headlineSmall!.apply(color: UColors.white))
                        : Obx(() => Text(controller.user.value.fullName.toUpperCase(), style: Theme.of(context).textTheme.headlineSmall!.apply(color: UColors.white))),
                    subtitle: Text(guest ? 'Para comprar y ver tus pedidos' : controller.user.value.email, style: Theme.of(context).textTheme.labelSmall!.apply(color: UColors.white)),
                    trailing: IconButton(
                      onPressed: () => guest ? Get.to(() => const LoginScreen()) : Get.to(() => ProfileScreen()),
                      icon: Icon(guest ? Iconsax.login_copy : Iconsax.edit_copy, color: UColors.white),
                    ),
                  )),
                  SizedBox(height: USizes.spaceBtwSections),
                ],
              ),
            ),

            // Body
            PagePadding(
              padding: EdgeInsets.all(USizes.defaultSpace),
              child: Column(
                children: [
                  // Account Settings
                  SectionHeading(
                    title: TextsSpanish.settingSectionTitle,
                    showActionButton: false,
                  ),
                  SizedBox(height: USizes.spaceBtwItems),
                  
                  // [ADDRESS]
                  SettingsMenuTile(
                    icon: Iconsax.safe_home_copy,
                    title: TextsSpanish.adressTitle,
                    subtitle: TextsSpanish.adressSubTitle,
                    onTap: () => auth.openWithLogin(() => UserAddressScreen()),
                  ),

                  // [CART]
                  SettingsMenuTile(
                    icon: Iconsax.shopping_cart_copy,
                    title: TextsSpanish.cartTitle,
                    subtitle: TextsSpanish.cartSubTitle,
                    onTap: () => Get.to(() => CartScreen()),
                  ),

                  // [ORDERS]
                  SettingsMenuTile(
                    icon: Iconsax.bag_tick_copy,
                    title: TextsSpanish.ordersTitle,
                    subtitle: TextsSpanish.ordersSubTitle,
                    onTap: () => auth.openWithLogin(() => OrderScreen()),
                  ),

                  // // [BANK ACCOUNT]
                  // SettingsMenuTile(
                  //   icon: Iconsax.bank_copy,
                  //   title: 'Bank Account',
                  //   subtitle: 'Withdraw balance to registered bank account',
                  // ),

                  // [COUPONS]
                  SettingsMenuTile(
                    icon: Iconsax.discount_shape_copy,
                    title: TextsSpanish.cuponTitle,
                    subtitle: TextsSpanish.cuponSubTitle,
                  ),
                  SettingsMenuTile(
                    icon: Iconsax.notification_copy,
                    title: TextsSpanish.notificationTitle,
                    subtitle: TextsSpanish.notificationSubTitle,
                  ),
                  SettingsMenuTile(
                    icon: Iconsax.security_card_copy,
                    title: TextsSpanish.privacyTitle,
                    subtitle: TextsSpanish.privacySubTitle,
                  ),

                  // App Settings
                  SizedBox(height: USizes.spaceBtwSections),
                  SectionHeading(
                    title: TextsSpanish.appSectionName,
                    showActionButton: false,
                  ),
                  SettingsMenuTile(
                    icon: Iconsax.document_upload_copy,
                    title: TextsSpanish.loadTitle,
                    subtitle: TextsSpanish.loadSubTitle,
                  ),
                  SettingsMenuTile(
                    icon: Iconsax.location_copy,
                    title: TextsSpanish.geolocationTitle,
                    subtitle: TextsSpanish.geolocationSubTitle,
                    trailing: Switch(value: true, onChanged: (value) {}),
                  ),
                  // SettingsMenuTile(
                  //   icon: Iconsax.security_user_copy,
                  //   title: TextsSpanish.saveModeTitle,
                  //   subtitle: TextsSpanish.saveModeTitle,
                  //   trailing: Switch(value: true, onChanged: (value) {}),
                  // ),
                  // SettingsMenuTile(
                  //   icon: Iconsax.safe_home_copy,
                  //   title: TextsSpanish.hdTitle,
                  //   subtitle: TextsSpanish.hdSubTitle,
                  //   trailing: Switch(value: true, onChanged: (value) {}),
                  // ),

                  // Logout Buttom
                  SizedBox(height: USizes.spaceBtwSections),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton(
                      onPressed: guest ? () => Get.to(() => const LoginScreen()) : auth.logout,
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(guest ? TextsSpanish.login : TextsSpanish.logout),
                    ),
                  ),
                  SizedBox(height: USizes.spaceBtwItems * 2.5),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
