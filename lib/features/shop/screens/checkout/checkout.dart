import 'package:e_commerce/common/layout/page_padding.dart';
import 'package:e_commerce/features/shop/controllers/shipping_controller.dart';
import 'package:e_commerce/common/widgets/appBar/appbar.dart';
import 'package:e_commerce/common/widgets/commmo_shapes/containers/rounded_container.dart';
import 'package:e_commerce/features/shop/controllers/cart_controller.dart';
import 'package:e_commerce/features/shop/controllers/product/order_controller.dart';
import 'package:e_commerce/features/shop/screens/cart/widgets/billing_address_section.dart';
import 'package:e_commerce/features/shop/screens/cart/widgets/billing_amount_section.dart';
import 'package:e_commerce/features/shop/screens/cart/widgets/billing_payment_section.dart';
import 'package:e_commerce/features/shop/screens/cart/widgets/cart_items..dart';
import 'package:e_commerce/features/shop/screens/cart/widgets/guest_contact_section.dart';
import 'package:e_commerce/data/repositories/authentication/authentication_repository.dart';
import 'package:e_commerce/features/shop/controllers/product/checkout_controller.dart';
import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/constants/loaders.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:e_commerce/utils/helpers/helper_functions.dart';
import 'package:e_commerce/utils/helpers/pricing_calculator.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:e_commerce/utils/helpers/formatter.dart';

class CheckoutScreen extends StatelessWidget {
  const CheckoutScreen({super.key});

  @override
  Widget build(BuildContext context) {

    final dark = HelperFunctions.isDarkMode(context);
    final cartController = CartController.instance;
    final orderController = Get.put(OrderController());


    return Scaffold(

      appBar: UAppBar(showBackArrow: true, title: Text('Finalizar compra', style: Theme.of(context).textTheme.headlineSmall)),
      
      body: SingleChildScrollView(
        child: PagePadding(
          // padding: EdgeInsets.all(USizes.defaultSpace),
          padding: EdgeInsets.only(
            top: 0,
            left: USizes.defaultSpace,
            right: USizes.defaultSpace,
            bottom: USizes.defaultSpace
          ),
          child: Column(
            children: [

              URoundedContainer(
                showBorder: true,
                padding: EdgeInsets.all(USizes.md),
                backgroundColor: dark ? UColors.black : UColors.grey,
                child: Column(
                  children: [
                    if (AuthenticationRepository.instance.isGuest) ...[
                      GuestContactSection(),
                      SizedBox(height: USizes.spaceBtwItems),
                    ],
                    BillingAddressSection(),
                    SizedBox(height: USizes.spaceBtwItems),
                    BillingPaymentSection(),
                    Divider(height: USizes.spaceBtwSections),
                    BillingAmountSection(),
                  ],
                ),
              ),
              SizedBox(height: USizes.spaceBtwSections),

              // Items in Cart
              CartItems(showAddRemoveButtons: false),
            ],
          ),
        ),
      ),
      bottomNavigationBar: PagePadding(
        // padding: const EdgeInsets.all(USizes.defaultSpace),
         padding: const EdgeInsets.only(
                top: USizes.defaultSpace / 2,
                left: USizes.defaultSpace,
                right: USizes.defaultSpace,
                bottom: USizes.defaultSpace,
              ),
        child:
            Obx(() {
              final subTotal = cartController.totalCartPrice.value;
              final totalAmount = PricingCalculator.total(cartController.cartItems, ShippingController.instance.destination);
              return ElevatedButton(
              onPressed: subTotal > 0
              ? () => orderController.processOrder(totalAmount)
              : () => Loaders.warningSnackBar(title: 'Tu carro está vacío', message: 'Agrega algunos artículos para continuar.'),
              style: ElevatedButton.styleFrom(
                backgroundColor: UColors.primary, // Button background color
                foregroundColor: Colors.white, // Text and icon color

                elevation: 5, // Shadow depth
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ), // Internal spacing
                minimumSize: const Size(150, 50), // Minimum width and height
                textStyle: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12), // Rounded corners
                ),
              ),
              child: Text(
                // A transfer is paid later, from the bank
                '${CheckoutController.instance.selectedPaymentMethod.value.name == 'Mercado Pago' ? 'Pagar' : 'Confirmar pedido'}  ${Formatter.clp(totalAmount)}',
              ),
            );
            }),
      ),
    );
  }
}
