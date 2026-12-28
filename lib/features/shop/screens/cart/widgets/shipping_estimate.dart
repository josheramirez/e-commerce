import 'package:e_commerce/features/personalization/controllers/address_controller.dart';
import 'package:e_commerce/features/personalization/screens/address/add_new_address.dart';
import 'package:e_commerce/features/shop/controllers/shipping_controller.dart';
import 'package:e_commerce/features/shop/models/cart_item_model.dart';
import 'package:e_commerce/utils/constants/chile.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:e_commerce/utils/helpers/formatter.dart';
import 'package:e_commerce/utils/helpers/pricing_calculator.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

/// Row with the shipping cost of [items]. Without a commune it asks for it.
class ShippingEstimate extends StatelessWidget {
  const ShippingEstimate({super.key, required this.items});

  /// It is called inside an Obx, so the cost follows the cart
  final Iterable<CartItemModel> Function() items;

  @override
  Widget build(BuildContext context) {
    final controller = ShippingController.instance;
    final theme = Theme.of(context).textTheme;
    return Obx(() {
      final destination = controller.destination;
      final cost = PricingCalculator.shippingCost(items(), destination);
      final loaded = controller.ratesLoaded.value;
      // The commune of a saved address is changed in the address
      final canChoose = AddressController.instance.selectedAddress.value.id.isEmpty;
      return InkWell(
        onTap: canChoose ? () => _choose(context) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: USizes.sm),
          child: Row(
            children: [
              const Icon(Iconsax.truck_fast_copy, size: 20),
              const SizedBox(width: USizes.sm),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: cost == null ? 'Calcula tu envío' : 'Envío a ${destination.city}',
                    children: [
                      if (cost != null && canChoose)
                        TextSpan(text: '  Cambiar', style: TextStyle(color: Theme.of(context).colorScheme.primary)),
                    ],
                  ),
                  style: theme.bodyMedium,
                ),
              ),
              if (cost == null)
                const Icon(Iconsax.arrow_right_3_copy, size: 16)
              else
                Text(!loaded ? 'Calculando…' : cost == 0 ? 'Gratis' : Formatter.clp(cost), style: theme.bodyMedium),
            ],
          ),
        ),
      );
    });
  }

  void _choose(BuildContext context) {
    if (!ShippingController.instance.ratesLoaded.value) ShippingController.instance.loadRates();
    showModalBottomSheet<void>(context: context, isScrollControlled: true, builder: (_) => const _PlaceSheet());
  }
}

class _PlaceSheet extends StatefulWidget {
  const _PlaceSheet();

  @override
  State<_PlaceSheet> createState() => _PlaceSheetState();
}

class _PlaceSheetState extends State<_PlaceSheet> {
  String region = ShippingController.instance.place.value.state;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(USizes.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('¿A dónde lo enviamos?', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: USizes.spaceBtwItems),
          PlaceField(
            label: 'Región',
            icon: Iconsax.activity_copy,
            options: chileRegions.keys.toList(),
            value: region,
            error: '',
            onChanged: (value) => setState(() => region = value),
          ),
          const SizedBox(height: USizes.spaceBtwInputFields),
          PlaceField(
            key: ValueKey(region),
            label: 'Comuna',
            icon: Iconsax.building_4_copy,
            options: chileRegions[region] ?? const [],
            value: ShippingController.instance.place.value.city,
            error: '',
            onChanged: (value) {
              ShippingController.instance.choose(region, value);
              Navigator.of(context).pop();
            },
          ),
          const SizedBox(height: USizes.spaceBtwItems),
        ],
      ),
    );
  }
}
