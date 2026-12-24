import 'package:e_commerce/common/widgets/commmo_shapes/containers/rounded_container.dart';
import 'package:e_commerce/features/personalization/controllers/address_controller.dart';
import 'package:e_commerce/features/personalization/models/address_model.dart';
import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:e_commerce/utils/helpers/helper_functions.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

class SingleAddress extends StatelessWidget {
  const SingleAddress({super.key, required this.address, required this.onTap, this.onEdit, this.onDelete});

  final AddressModel address;
  final VoidCallback onTap;

  /// Without them, the buttons are not shown
  final VoidCallback? onEdit, onDelete;

  @override
  Widget build(BuildContext context) {
    final controller = AddressController.instance;
    final dark = HelperFunctions.isDarkMode(context);

    return Obx(() {
      final selectedAddressId = controller.selectedAddress.value.id;
      final selectedAddress = selectedAddressId == address.id;

      return InkWell(
        onTap: onTap,
        child: URoundedContainer(
          padding: EdgeInsets.all(USizes.md),
          width: double.infinity,
          showBorder: true,
          backgroundColor: selectedAddress
              ? UColors.secondary.withValues(alpha: 0.3)
              : Colors.transparent,
          borderColor: selectedAddress
              ? Colors.transparent
              : dark
              ? UColors.darkGrey
              : UColors.grey,
          margin: EdgeInsets.only(bottom: USizes.spaceBtwItems),
          child: Stack(
            children: [
              // Icon
              Positioned(
                right: 5,
                top: 0,
                child: Container(
                  color: Colors.transparent,
                  child: Icon(
                    selectedAddress ? Iconsax.tick_circle_copy : null,
                    color: selectedAddress
                        ? dark
                              ? UColors.light
                              : UColors.dark
                        : null,
                  ),
                ),
              ),

              // Column data
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name
                  Text(
                    address.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  SizedBox(height: USizes.sm / 2),

                  // Phone Number
                  Text(
                    address.formattedPhoneNumber,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: USizes.sm / 2),

                  // Address
                  Text(
                    address.toString(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    // softWrap: true,
                  ),
                  SizedBox(height: USizes.defaultSpace / 2),
                  if (onEdit != null && onDelete != null)
                    Row(
                      children: [
                        TextButton.icon(onPressed: onEdit, icon: const Icon(Iconsax.edit_2_copy, size: 18), label: const Text('Editar')),
                        TextButton.icon(onPressed: onDelete, icon: const Icon(Iconsax.trash_copy, size: 18), label: const Text('Eliminar')),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      );
    });
  }
}
