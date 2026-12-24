import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:e_commerce/utils/helpers/helper_functions.dart';
import 'package:flutter/material.dart';

class StoreChip extends StatelessWidget {
  const StoreChip({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = HelperFunctions.isDarkMode(context);

    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: USizes.sm, vertical: USizes.sm),
      labelStyle: TextStyle(color: selected || dark ? UColors.white : UColors.black),
      backgroundColor: dark ? UColors.dark : UColors.white,
      side: BorderSide(color: selected ? UColors.primary : (dark ? UColors.darkerGrey : UColors.grey)),
      shape: const StadiumBorder(),
    );
  }
}
