import 'package:e_commerce/data/repositories/authentication/authentication_repository.dart';
import 'package:e_commerce/common/widgets/appBar/appbar.dart';
import 'package:e_commerce/common/widgets/products/cart/cart_counter_icon.dart';
import 'package:e_commerce/common/widgets/shimmer/shimmer_effect.dart';
import 'package:e_commerce/data/repositories/user/user_repository.dart';
import 'package:e_commerce/features/personalization/controllers/user_controller.dart';
import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class HomeAppbar extends StatelessWidget {
  const HomeAppbar({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(UserController());
    final guest = AuthenticationRepository.instance.isGuest;
    
    return UAppBar(
      maxWidth: USizes.pageWidth,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(guest ? "Te damos la bienvenida a" : "Hola", style: Theme.of(context).textTheme.labelMedium!.apply(color: UColors.grey)),
          Obx(() {
            if (controller.profileLoading.value) {
              // Display a shimer loader while user profile is being loaded
              return const ShimmerEffect(width: 80, height: 15);
            }else{
              return Text(guest ? 'LA COPIACHINA' : controller.user.value.fullName.toUpperCase(), style: Theme.of(context).textTheme.headlineSmall!.apply(color: UColors.white));
            }
            }
          ),
        
        ],
      ),
      actions: [CardCounterIcon(iconColor: UColors.white)],
    );
  }
}
