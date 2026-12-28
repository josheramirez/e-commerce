import 'package:e_commerce/data/repositories/authentication/authentication_repository.dart';
import 'package:e_commerce/data/repositories/order/order_repository.dart';
import 'package:e_commerce/features/shop/controllers/product/checkout_controller.dart';
import 'package:e_commerce/features/shop/screens/checkout/checkout.dart';
import 'package:e_commerce/features/shop/screens/home/home.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:e_commerce/utils/validators/validator.dart';
import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

/// Email of a visitor who buys without an account. Who has one can log in and come back here.
class GuestContactSection extends StatelessWidget {
  const GuestContactSection({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = CheckoutController.instance;
    return Form(
      key: controller.emailFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeading(
            title: 'Tu correo',
            buttonTitle: 'Ya tengo cuenta',
            onPressed: () => AuthenticationRepository.instance.openWithLogin(() => const CheckoutScreen()),
          ),
          const SizedBox(height: USizes.spaceBtwItems / 2),
          TextFormField(
            controller: controller.email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            validator: (value) => Validator.validateEmail(value?.trim()),
            decoration: const InputDecoration(
              prefixIcon: Icon(Iconsax.direct_right_copy),
              labelText: 'Correo',
              helperText: OrderRepository.sendsEmails ? 'Te enviaremos el pedido y los datos para pagar' : 'Para contactarte por tu pedido',
              helperMaxLines: 2,
            ),
          ),
        ],
      ),
    );
  }
}
