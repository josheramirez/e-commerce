import 'package:e_commerce/common/layout/page_padding.dart';
import 'package:e_commerce/common/images/circular_image.dart';
import 'package:e_commerce/common/widgets/appBar/appbar.dart';
import 'package:e_commerce/common/widgets/shimmer/shimmer_effect.dart';
import 'package:e_commerce/features/personalization/controllers/user_controller.dart';
import 'package:e_commerce/features/personalization/screens/profile/change_name.dart';
import 'package:e_commerce/features/shop/screens/home/home.dart';
import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/constants/images.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:e_commerce/utils/helpers/helper_functions.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = UserController.instance;
    final dark = HelperFunctions.isDarkMode(context);

    return Scaffold(
      backgroundColor: dark?UColors.dark:Colors.transparent,
      appBar: UAppBar(showBackArrow: true, title: Text('Perfil')),
      body: SingleChildScrollView(
        child: PagePadding(
          padding: EdgeInsets.only(bottom:USizes.defaultSpace, left:USizes.defaultSpace, right: USizes.defaultSpace ),
          child: Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: Column(
                  children: [
                    Obx(() {
                      final networkImage = controller.user.value.profilePicture;
                      final image = networkImage.isNotEmpty ? networkImage : Images.user;
                      return controller.imageUploading.value
                        ? ShimmerEffect(width: 120, height: 120, radius: 120)
                        : CircularImage(image: image, width: 110, height: 110, fit: BoxFit.cover);

                    }),
                    TextButton(onPressed: () => controller.uploadUserProfilePicture(), child: Text('Cambiar Foto Perfil'))
                  ],
                ),
              ),

              // Details
              SizedBox(height: USizes.spaceBtwItems / 2 ),
              Divider(),
              SizedBox(height: USizes.spaceBtwItems),
              SectionHeading(title: 'Información del Perfil', showActionButton: false),
              SizedBox(height: USizes.spaceBtwItems),
            
              ProfileMenu(title: 'Nombre', value: controller.user.value.fullName, onPressed: () => Get.to(() => ChangeNameScreen())),
              ProfileMenu(title: 'Usuario', value: controller.user.value.username, onPressed: (){}),
              SizedBox(height: USizes.spaceBtwItems),
              Divider(),
              SizedBox(height: USizes.spaceBtwItems),
              
              SectionHeading(title: 'Información Personal', showActionButton: false),
              SizedBox(height: USizes.spaceBtwItems),
              ProfileMenu(title: 'ID de usuario', value: controller.user.value.id, onPressed: (){}, icon: Iconsax.copy_copy,),
              ProfileMenu(title: 'Correo', value: controller.user.value.email, onPressed: (){}),
              ProfileMenu(title: 'Teléfono', value: controller.user.value.phoneNumber, onPressed: (){}),
              ProfileMenu(title: 'Género', value: 'Sin especificar', onPressed: (){}),
              ProfileMenu(title: 'Fecha de nacimiento', value: 'Sin especificar', onPressed: (){}),
              Divider(),
              SizedBox(height: USizes.spaceBtwItems),

              Center(
                child: TextButton(
                  onPressed: () => controller.deleteAccountWarningPopup(), 
                  child: Text('Eliminar Cuenta', style: TextStyle(color: Colors.red)),
                ),
              )
            ],
          ),  
        ),
      ),
    );
  }
}

class ProfileMenu extends StatelessWidget {
  const ProfileMenu({
    super.key, this.icon = Iconsax.arrow_right_3_copy, required this.onPressed, required this.title, required this.value,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final String title, value;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: USizes.spaceBtwItems / 1.5),
        child: Row(
          children: [
            Expanded(flex: 3, child: Text(title, style: Theme.of(context).textTheme.bodySmall, overflow: TextOverflow.ellipsis)),
            Expanded(flex: 5, child: Text(value, style: Theme.of(context).textTheme.bodyMedium, overflow: TextOverflow.ellipsis)),
            Expanded(child: Icon(icon, size: 18)),
          ],
        ),
      ),
    );
  }
}