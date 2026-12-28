import 'package:e_commerce/common/layout/page_padding.dart';
import 'package:e_commerce/common/widgets/appBar/appbar.dart';
import 'package:e_commerce/common/widgets/products/cart/cart_item.dart';
import 'package:e_commerce/features/shop/models/order_model.dart';
import 'package:e_commerce/features/shop/screens/order/widgets/transfer_card.dart';
import 'package:e_commerce/features/shop/screens/payment/payment.dart';
import 'package:e_commerce/utils/constants/enums.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:e_commerce/utils/helpers/formatter.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

/// Everything about an order: its state, how to pay it, the products and the address
class OrderDetailScreen extends StatelessWidget {
  const OrderDetailScreen({super.key, required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final address = order.address;
    final shipping = order.shippingCost;

    Widget amount(String label, String value, {TextStyle? style}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: USizes.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(label, style: style ?? theme.bodyMedium), Text(value, style: style ?? theme.bodyMedium)],
      ),
    );

    return Scaffold(
      appBar: UAppBar(showBackArrow: true, title: Text('Detalle del pedido', style: theme.headlineSmall)),
      body: SingleChildScrollView(
        child: PagePadding(
          padding: const EdgeInsets.fromLTRB(USizes.defaultSpace, 0, USizes.defaultSpace, USizes.defaultSpace),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Pedido ${order.id}', style: theme.titleMedium),
              Text(order.formattedOrderDate, style: theme.bodyMedium),
              const SizedBox(height: USizes.spaceBtwItems),
              _Progress(order: order),
              const SizedBox(height: USizes.spaceBtwItems),

              if (order.awaitsTransfer) ...[
                TransferCard(orderId: order.id, total: order.totalAmount, payBefore: order.payBefore),
                const SizedBox(height: USizes.spaceBtwItems),
              ] else if (order.canBePaid) ...[
                ElevatedButton(
                  onPressed: () => Get.to(() => PaymentScreen(orderId: order.id, total: order.totalAmount)),
                  child: const Text('Pagar'),
                ),
                const SizedBox(height: USizes.spaceBtwItems),
              ],

              Text('Productos', style: theme.titleMedium),
              const SizedBox(height: USizes.spaceBtwItems / 2),
              for (final item in order.items) ...[
                CartItem(cartItem: item, maxLines: 2),
                amount('Cantidad: ${item.quantity}', Formatter.clp(item.price * item.quantity)),
                const SizedBox(height: USizes.spaceBtwItems / 2),
              ],
              const Divider(),
              if (shipping != null) ...[
                amount('Subtotal', Formatter.clp(order.totalAmount - shipping)),
                amount('Envío', shipping == 0 ? 'Gratis' : Formatter.clp(shipping)),
              ],
              amount('Total', Formatter.clp(order.totalAmount), style: theme.titleMedium),
              amount('Pago', order.paymentMethod),

              if (address != null) ...[
                const SizedBox(height: USizes.spaceBtwItems),
                Text('Entrega', style: theme.titleMedium),
                const SizedBox(height: USizes.spaceBtwItems / 2),
                Text('${address.name} · ${address.phoneNumber}', style: theme.bodyMedium),
                Text('$address', style: theme.bodyMedium),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The steps of the order, with the ones already done
class _Progress extends StatelessWidget {
  const _Progress({required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    if (order.status == OrderStatus.cancelled) {
      return Row(children: [
        Icon(Iconsax.close_circle_copy, color: Theme.of(context).colorScheme.error),
        const SizedBox(width: USizes.sm),
        Text('Pedido cancelado', style: theme.bodyLarge),
      ]);
    }
    const steps = [OrderStatus.pending, OrderStatus.processing, OrderStatus.shipped, OrderStatus.delivered];
    final current = steps.indexOf(order.status);
    final delivery = order.deliveryDate == null || current == 3 ? '' : ' (estimado: ${order.formattedDeliveryDate})';
    final names = ['Pedido recibido', 'Pago confirmado, en preparación', 'En camino', 'Entregado$delivery'];
    return Column(
      children: [
        for (final (index, name) in names.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: USizes.xs),
            child: Row(children: [
              Icon(
                index <= current ? Iconsax.tick_circle : Iconsax.record_circle_copy,
                color: index <= current ? Colors.green : Colors.grey,
                semanticLabel: index <= current ? 'Listo' : 'Pendiente',
              ),
              const SizedBox(width: USizes.sm),
              Expanded(
                child: Text(name, style: index == current ? theme.bodyLarge!.apply(fontWeightDelta: 2) : theme.bodyMedium),
              ),
            ]),
          ),
      ],
    );
  }
}
