import 'package:e_commerce/common/widgets/shimmer/image_shimmer.dart';
import 'package:e_commerce/common/images/sized_image.dart';
import 'package:e_commerce/common/widgets/commmo_shapes/containers/rounded_container.dart';
import 'package:e_commerce/features/shop/controllers/product/checkout_controller.dart';
import 'package:e_commerce/features/shop/screens/home/home.dart';
import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/constants/images.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:e_commerce/utils/helpers/helper_functions.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/state_manager.dart';

class BillingPaymentSection extends StatelessWidget {
  const BillingPaymentSection({super.key});

  @override
  Widget build(BuildContext context) {

    final dark = HelperFunctions.isDarkMode(context);
    final controller = Get.put(CheckoutController());
    
    return Column(
      children: [
        SectionHeading(title: 'Método de Pago', showActionButton: CheckoutController.showMercadoPago, buttonTitle: 'Cambiar', onPressed: () => controller.selectPaymentMethod(context)),
        SizedBox(height: USizes.spaceBtwItems / 2),
        Obx(
          () => Row(
            children: [
              URoundedContainer(
                width: 60,
                height: 40,
                backgroundColor: dark ? UColors.light : UColors.white,
                padding: EdgeInsets.all(5),
                child: Image(image: sizedImage(context, AssetImage(controller.selectedPaymentMethod.value.image), 60), fit: BoxFit.contain, frameBuilder: imageShimmer()),
              ),
              SizedBox(width: USizes.spaceBtwItems / 2),
              Text(controller.selectedPaymentMethod.value.name, style: Theme.of(context).textTheme.bodyLarge),
            ],
          ),
        )
      ],
    );
  }
}