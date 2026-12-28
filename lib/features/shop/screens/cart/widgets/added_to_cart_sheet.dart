import 'package:e_commerce/common/widgets/products/cart/cart_item.dart';
import 'package:e_commerce/features/shop/models/cart_item_model.dart';
import 'package:e_commerce/features/shop/screens/cart/cart.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Confirms that a product was added, and asks what to do next
class AddedToCartSheet extends StatelessWidget {
  const AddedToCartSheet({super.key, required this.item});

  final CartItemModel item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.scaffoldBackgroundColor,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(USizes.cardRadiusLg)),
      child: Padding(
        padding: const EdgeInsets.all(USizes.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Agregado al carro', style: theme.textTheme.titleMedium),
            const SizedBox(height: USizes.spaceBtwItems),
            CartItem(cartItem: item, maxLines: 2),
            Text('Cantidad: ${item.quantity}', style: theme.textTheme.bodyMedium),
            const SizedBox(height: USizes.spaceBtwItems),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                Get.to(() => const CartScreen());
              },
              child: const Text('Ver carro'),
            ),
            const SizedBox(height: USizes.spaceBtwItems / 2),
            OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Seguir comprando')),
          ],
        ),
      ),
    );
  }
}
