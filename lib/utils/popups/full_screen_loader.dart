import 'dart:math';

import 'package:e_commerce/common/widgets/loaders/animation_loader.dart';
import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/constants/images.dart';
import 'package:e_commerce/utils/helpers/helper_functions.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class FullScreenLoader {
  /// The cat of the logo waves while the user waits
  static void openLoadingDialog(String text) {
    showDialog(
      context: Get.overlayContext!,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: Container(
          color: HelperFunctions.isDarkMode(Get.context!)
              ? UColors.dark
              : UColors.white,
          width: double.infinity,
          height: double.infinity,
          child: AnimationLoaderWidget(
            text: text,
            animation: Images.logoAnimation,
            side: min(280, MediaQuery.sizeOf(context).shortestSide * 0.6),
          ),
        ),
      ),
    );
  }

  static stopLoading(){
    // close the dialog using the Navigator
    Navigator.of(Get.overlayContext!).pop();
  }
}

