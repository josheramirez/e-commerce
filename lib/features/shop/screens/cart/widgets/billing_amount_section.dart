import 'package:e_commerce/features/personalization/controllers/address_controller.dart';
import 'package:e_commerce/features/shop/controllers/cart_controller.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:e_commerce/utils/helpers/pricing_calculator.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class BillingAmountSection extends StatelessWidget {
  const BillingAmountSection({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = CartController.instance;

final chileanPesoFormat = NumberFormat.currency(
  locale: 'es_CL',
  symbol: ' ', // or 'CLP\$'
  decimalDigits: 0, // CLP typically doesn't use cents
);


    return Obx(() {
      final subTotal = controller.totalCartPrice.value;
      final address = AddressController.instance.selectedAddress.value;
      final shipping = PricingCalculator.shippingCost(controller.cartItems, address);
      final weight = PricingCalculator.shippingRates.value.weightOf(controller.cartItems);
      return Column(
      children: [

        // SubTotal
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Subtotal', style: Theme.of(context).textTheme.bodyMedium),
            Text('\$${chileanPesoFormat.format(subTotal)}', style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
        SizedBox(height: USizes.spaceBtwItems/2),

        // Shipping Fee
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Costo de Envío (${NumberFormat('0.##', 'es_CL').format(weight / 1000)} kg)', style: Theme.of(context).textTheme.bodyMedium),
            Text(
              switch (shipping) {
                null => 'Falta la comuna',
                0 => 'Gratis',
                _ => '\$${chileanPesoFormat.format(shipping)}',
              },
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
        SizedBox(height: USizes.spaceBtwItems/2),
        
        // Tax Fee
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Impuestos Adicionales', style: Theme.of(context).textTheme.bodyMedium),
             Text('\$${chileanPesoFormat.format(PricingCalculator.tax(subTotal))}', style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
        SizedBox(height: USizes.spaceBtwItems/2),

        // Order Total
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Total', style: Theme.of(context).textTheme.bodyMedium),
             Text('\$${chileanPesoFormat.format(PricingCalculator.total(controller.cartItems, address))}', style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
        SizedBox(height: USizes.spaceBtwItems/2),
      ],
    );
    });
  }
}
