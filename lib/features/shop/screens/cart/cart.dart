import 'package:e_commerce/data/repositories/authentication/authentication_repository.dart';
import 'package:e_commerce/common/layout/page_padding.dart';
import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/common/widgets/appBar/appbar.dart';
import 'package:e_commerce/common/widgets/loaders/animation_loader.dart';
import 'package:e_commerce/data/services/WhatsAppUtil.dart';
import 'package:e_commerce/features/shop/controllers/cart_controller.dart';
import 'package:e_commerce/features/shop/controllers/shipping_controller.dart';
import 'package:e_commerce/features/shop/screens/cart/widgets/cart_items..dart';
import 'package:e_commerce/features/shop/screens/cart/widgets/shipping_estimate.dart';
import 'package:e_commerce/utils/helpers/formatter.dart';
import 'package:e_commerce/utils/helpers/pricing_calculator.dart';
import 'package:e_commerce/features/shop/screens/checkout/checkout.dart';
import 'package:e_commerce/navigation_menu.dart';
import 'package:e_commerce/utils/constants/images.dart';
import 'package:e_commerce/utils/constants/loaders.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  /// Without an account: the bot asks for the address. The cart is kept, in case the message is not sent.
  Future<void> _orderByWhatsApp() async {
    final items = CartController.instance.cartItems;
    if (items.isEmpty) return;
    final opened = await WhatApputil.openWhatsApp(phoneNumber: WhatApputil.ordersPhone, message: WhatApputil.orderMessage(items));
    if (!opened) Loaders.errorSnackBar(title: 'WhatsApp', message: 'No se pudo abrir WhatsApp. Inténtalo de nuevo.');
  }

  @override
  Widget build(BuildContext context) {
    final controller = CartController.instance;

    return Scaffold(
      // backgroundColor: Colors.white,

      appBar: UAppBar(
        showBackArrow: true,
        title: Text('Carro', style: Theme.of(context).textTheme.headlineSmall),
      ),

      body: Obx(() {
        final emptyWidget = AnimationLoaderWidget(
          text: 'Whop! El carro esta Vacio.',
          animation: Images.cartEmptyAnimation,
          showAction: true,
          actionText: 'Vamos a llenarlo',
          onActionPressed: () => Get.off(() => const NavigationMenu()),
        );

        return controller.cartItems.isEmpty
            ? emptyWidget
            : SingleChildScrollView(
                // physics: const AlwaysScrollableScrollPhysics(),
                child: PagePadding(
                  padding: EdgeInsets.only(
                    top: 0,
                    left: USizes.defaultSpace,
                    right: USizes.defaultSpace,
                    bottom: USizes.defaultSpace
                  ),
                  child: CartItems(),
                ),
              );
      }),

      // Totals and checkout
      bottomNavigationBar: Obx(() {
        if (controller.cartItems.isEmpty) return const SizedBox();
        final theme = Theme.of(context).textTheme;
        final shipping = ShippingController.instance;
        final total = PricingCalculator.total(controller.cartItems, shipping.destination);
        final withShipping = shipping.ratesLoaded.value && PricingCalculator.shippingCost(controller.cartItems, shipping.destination) != null;
        return PagePadding(
          padding: const EdgeInsets.only(
            top: USizes.defaultSpace / 2,
            left: USizes.defaultSpace,
            right: USizes.defaultSpace,
            bottom: USizes.defaultSpace,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ShippingEstimate(items: () => controller.cartItems.toList()),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(child: Text(withShipping ? 'Total con envío' : 'Subtotal, sin envío', style: theme.titleMedium)),
                  Text(Formatter.clp(withShipping ? total : controller.totalCartPrice.value), style: theme.titleMedium),
                ],
              ),
              const SizedBox(height: USizes.spaceBtwItems / 2),
              ElevatedButton(
                onPressed: () => AuthenticationRepository.instance.openCheckout(() => const CheckoutScreen()),
                style: ElevatedButton.styleFrom(
                  backgroundColor: UColors.primary, // Button background color
                  foregroundColor: Colors.white, // Text and icon color
                  elevation: 5, // Shadow depth
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16), // Internal spacing
                  minimumSize: const Size(150, 50), // Minimum width and height
                  textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), // Rounded corners
                ),
                child: const Text('Continuar compra'),
              ),
              if (WhatApputil.showOrders) ...[
                const SizedBox(height: USizes.spaceBtwItems / 2),
                TextButton.icon(
                  onPressed: _orderByWhatsApp,
                  icon: const Icon(Iconsax.message_copy),
                  label: const Text('¿Prefieres pedir por WhatsApp?'),
                ),
              ],
            ],
          ),
        );
      }),
    );
  }
}
