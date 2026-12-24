import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

class RatingAndShare extends StatelessWidget {
  const RatingAndShare({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Ratting
        Row(
          children: [
            const Icon(Iconsax.star, color: UColors.secondary, size: 24),
            SizedBox(width: USizes.spaceBtwItems / 2),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '5.0', style: Theme.of(context).textTheme.bodyLarge),
                  const TextSpan(text: '(100)')
                ] 
              )
            )
          ],
        ),
        IconButton(onPressed: (){}, icon: Icon(Icons.share, size: USizes.iconMd))
      ],
    );
  }
}

