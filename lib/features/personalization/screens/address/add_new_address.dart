import 'package:e_commerce/common/layout/page_padding.dart';
import 'package:e_commerce/utils/constants/chile.dart';
import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/common/widgets/appBar/appbar.dart';
import 'package:e_commerce/features/personalization/controllers/address_controller.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:e_commerce/utils/validators/validator.dart';
import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

class AddNewAddressScreen extends StatelessWidget {
  const AddNewAddressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AddressController.instance;

    return Scaffold(
      appBar: UAppBar(showBackArrow: true, title: Text(controller.editing == null ? 'Nueva Dirección' : 'Editar Dirección')),
      body: SingleChildScrollView(
        child: PagePadding(
          padding: EdgeInsets.all(USizes.defaultSpace),
          child: Form(
            key: controller.addressFormKey,
            child: Column(
              children: [

                // Name
                TextFormField(
                  controller: controller.name,
                  textInputAction: TextInputAction.next,
                  validator: (value) => Validator.required(value, 'Ingresa un nombre'),
                  decoration: InputDecoration(prefixIcon: Icon(Iconsax.user_copy), labelText: 'Nombre', border: OutlineInputBorder()),
                ),
                SizedBox(height: USizes.spaceBtwInputFields),
                
                // Phone
                TextFormField(
                  controller: controller.phoneNumber,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  validator: Validator.validatePhoneNumber,
                  decoration: InputDecoration(prefixIcon: Icon(Iconsax.mobile_copy),labelText: 'Teléfono')),
                SizedBox(height: USizes.spaceBtwInputFields),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start, // Aligned when one shows an error
                  children: [

                    // Street
                    Expanded(
                      child: TextFormField(
                        controller: controller.street,
                        textInputAction: TextInputAction.next,
                        validator: (value) => Validator.required(value, 'Ingresa la calle'), 
                        decoration: const InputDecoration(prefixIcon: Icon(Iconsax.building_3_copy), border: OutlineInputBorder(), labelText: 'Calle'),
                      ),
                    ),
                    SizedBox(width: USizes.spaceBtwInputFields),

                    // Postal Code
                    Expanded(
                      child: TextFormField(
                        controller: controller.postalCode,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(prefixIcon: Icon(Iconsax.code_copy),border: OutlineInputBorder(), labelText: 'Cód. Postal', helperText: 'Opcional'),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: USizes.spaceBtwInputFields),
                // Region and commune: from a list, because the shipping cost depends on them
                ValueListenableBuilder(
                  valueListenable: controller.state,
                  builder: (_, region, _) => Column(
                    children: [
                      PlaceField(
                        label: 'Región',
                        icon: Iconsax.activity_copy,
                        options: chileRegions.keys.toList(),
                        value: region.text,
                        error: 'Elige la región',
                        onChanged: (value) {
                          controller.city.clear();
                          controller.state.text = value;
                        },
                      ),
                      SizedBox(height: USizes.spaceBtwInputFields),
                      PlaceField(
                        key: ValueKey(region.text), // Another region starts without commune
                        label: 'Comuna',
                        icon: Iconsax.building_4_copy,
                        options: chileRegions[region.text] ?? const [],
                        value: controller.city.text,
                        error: 'Elige la comuna',
                        onChanged: (value) => controller.city.text = value,
                      ),
                    ],
                  ),
                ),
                SizedBox(height: USizes.defaultSpace),

                // Button Save
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: controller.saveAddress,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: UColors.primary, // Button background color
                      foregroundColor: Colors.white, // Text and icon color
                      elevation: 5, // Shadow depth
                      padding: const EdgeInsets.symmetric(horizontal: 32,vertical: 16), // Internal spacing
                      minimumSize: const Size(150,50,), // Minimum width and height
                      textStyle: const TextStyle(fontSize: 18,fontWeight: FontWeight.bold,),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), // Rounded corners
                      ),
                    ),
                    child: Text('Guardar'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// List of regions or communes
class PlaceField extends StatelessWidget {
  const PlaceField({
    super.key,
    required this.label,
    required this.icon,
    required this.options,
    required this.value,
    required this.error,
    required this.onChanged,
  });

  final String label, value, error;
  final IconData icon;
  final List<String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: options.contains(value) ? value : null,
      isExpanded: true,
      menuMaxHeight: 420,
      items: [for (final option in options) DropdownMenuItem(value: option, child: Text(option))],
      onChanged: options.isEmpty ? null : (value) => onChanged(value!),
      validator: (value) => value == null ? error : null,
      decoration: InputDecoration(
        prefixIcon: Icon(icon),
        labelText: label,
        border: const OutlineInputBorder(),
        helperText: options.isEmpty ? 'Primero elige la región' : null,
      ),
    );
  }
}
