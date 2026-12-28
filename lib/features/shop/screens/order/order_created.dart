import 'package:e_commerce/common/widgets/commmo_shapes/containers/rounded_container.dart';
import 'package:e_commerce/common/layout/page_padding.dart';
import 'package:e_commerce/common/widgets/loaders/animation_loader.dart';
import 'package:e_commerce/data/repositories/authentication/authentication_repository.dart';
import 'package:e_commerce/data/repositories/order/order_repository.dart';
import 'package:e_commerce/features/shop/screens/order/order.dart';
import 'package:e_commerce/features/shop/screens/order/widgets/transfer_card.dart';
import 'package:e_commerce/navigation_menu.dart';
import 'package:e_commerce/utils/constants/images.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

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
                // The space is kept while the file loads, so the text doesn't jump
                const Center(
                  child: SizedBox.square(
                    dimension: 200,
                    child: AppAnimation(asset: Images.orderCompleteAnimation, side: 200, repeat: false),
                  ),
                ),
                const SizedBox(height: USizes.spaceBtwItems / 2),
                Text('¡Recibimos tu pedido!', style: theme.headlineSmall, textAlign: TextAlign.center),
                Text('Pedido $orderId', style: theme.labelLarge, textAlign: TextAlign.center),
                const SizedBox(height: USizes.spaceBtwItems / 2),
                Text(
                  'Solo falta el pago para que lo preparemos.${email.isEmpty || !OrderRepository.sendsEmails ? '' : ' Te enviamos estos datos a $email.'}',
                  style: theme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: USizes.spaceBtwItems),
                TransferCard(orderId: orderId, total: total, justMade: true),
                const SizedBox(height: USizes.spaceBtwItems),
                if (guest) ...[const _AccountInvitation(), const SizedBox(height: USizes.spaceBtwItems)],
                OutlinedButton(
                  onPressed: () {
                    Get.offAll(() => const NavigationMenu());
                    Get.to(() => const OrderScreen());
                  },
                  child: const Text('Ver mis pedidos'),
                ),
                TextButton(onPressed: () => Get.offAll(() => const NavigationMenu()), child: const Text('Seguir comprando')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Invites who bought without an account to keep the order in one. The login moves it there.
class _AccountInvitation extends StatelessWidget {
  const _AccountInvitation();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return URoundedContainer(
      showBorder: true,
      backgroundColor: Colors.transparent,
      padding: const EdgeInsets.all(USizes.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Guarda este pedido en tu cuenta', style: theme.titleMedium),
          const SizedBox(height: USizes.spaceBtwItems / 2),
          Text(
            'Podrás seguirlo desde cualquier dispositivo. Sin una cuenta, solo lo verás en este.',
            style: theme.bodyMedium,
          ),
          const SizedBox(height: USizes.spaceBtwItems),
          OutlinedButton(
            onPressed: () => AuthenticationRepository.instance.openWithLogin(() => const OrderScreen()),
            child: const Text('Crear cuenta o iniciar sesión'),
          ),
        ],
      ),
    );
  }
}
