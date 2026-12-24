import 'package:e_commerce/common/layout/page_padding.dart';
import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/helpers/helper_functions.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

class UAppBar extends StatelessWidget implements PreferredSizeWidget {
  const UAppBar({
    super.key,
    this.title,
    this.showBackArrow = false,
    this.leadingIcon,
    this.actions,
    this.leadingOnPressed,
    this.maxWidth = double.infinity,
  });

  final Widget? title;
  final bool showBackArrow;
  final IconData? leadingIcon;
  final List<Widget>? actions;
  final VoidCallback? leadingOnPressed;
  /// To line up the title with the content on wide windows
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final dark = HelperFunctions.isDarkMode(context);
    return PagePadding(
      maxWidth: maxWidth,
      padding: const EdgeInsets.only(
        top: 5,
        bottom: 10,
        left: 8,
        right: 15,
      ),
      child: AppBar(
        surfaceTintColor: Colors.transparent,
        backgroundColor: Colors.transparent,
        automaticallyImplyLeading: false,

        // Leading
        leading: 
            showBackArrow?
              dark?
              Padding(
                padding: const EdgeInsets.all(7.0), // Keeps the circle perfectly bounded
                child: Container(

                  decoration: BoxDecoration(
                    color: UColors.dark, // Background color
                    shape: BoxShape.circle,  // Makes the container circular
                  ),
                  child: IconButton(
                    icon: const Icon(Iconsax.arrow_left_copy),
                    onPressed: () => Get.back(),
                  ),
                ),
              )
              :
              IconButton(
                onPressed: () => Get.back(),
                icon: Icon(Iconsax.arrow_left_copy),
              )
            : 
            leadingIcon != null? 
              IconButton(onPressed: leadingOnPressed, icon: Icon(leadingIcon))
              : 
              null,

        title: title,
        actions: actions,
      ),
    );
  }

  @override
  // Size get preferredSize => throw UnimplementedError();
  Size get preferredSize => Size.fromHeight(80); // Default height
}
