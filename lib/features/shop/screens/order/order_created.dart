import 'package:e_commerce/common/layout/page_padding.dart';
import 'package:e_commerce/data/repositories/authentication/authentication_repository.dart';
import 'package:e_commerce/features/shop/screens/order/order.dart';
import 'package:e_commerce/features/shop/screens/order/widgets/transfer_card.dart';
import 'package:e_commerce/navigation_menu.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

/// The order was made: shows how to pay it
class OrderCreatedScreen extends StatelessWidget {
  const OrderCreatedScreen({super.key, required this.orderId, required this.total, this.email = '', this.guest = false});

  final String orderId, email;
  final double total;

  /// Bought without an account
  final bool guest;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: PagePadding(
            maxWidth: USizes.formWidth,
            padding: const EdgeInsets.all(USizes.defaultSpace),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Iconsax.tick_circle_copy, size: 64, color: Colors.green),
                const SizedBox(height: USizes.spaceBtwItems / 2),
                Text('¡Recibimos tu pedido!', style: theme.headlineSmall, textAlign: TextAlign.center),
                Text('Pedido $orderId', style: theme.labelLarge, textAlign: TextAlign.center),
                const SizedBox(height: USizes.spaceBtwItems / 2),
                Text(
                  'Solo falta el pago para que lo preparemos.${email.isEmpty ? '' : ' Te enviamos estos datos a $email.'}',
                  style: theme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: USizes.spaceBtwItems),
                TransferCard(orderId: orderId, total: total, justMade: true),
                const SizedBox(height: USizes.spaceBtwItems),
                OutlinedButton(
                  onPressed: () {
                    Get.offAll(() => const NavigationMenu());
                    Get.to(() => const OrderScreen());
                  },
                  child: const Text('Ver mis pedidos'),
                ),
                TextButton(onPressed: () => Get.offAll(() => const NavigationMenu()), child: const Text('Seguir comprando')),
                if (guest)
                  TextButton(
                    onPressed: () => AuthenticationRepository.instance.openWithLogin(() => const OrderScreen()),
                    child: const Text('Guardar este pedido en una cuenta'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
