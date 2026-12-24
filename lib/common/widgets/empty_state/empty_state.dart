import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

/// Icon and text for a list without products, with an optional button below.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, this.action});

  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Iconsax.search_normal_1_copy, size: 48, color: UColors.darkGrey),
        const SizedBox(height: USizes.md),
        Text('Sin resultados', style: Theme.of(context).textTheme.titleMedium),
        ?action,
      ],
    );
  }
}
