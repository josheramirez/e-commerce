import 'package:e_commerce/data/repositories/order/order_repository.dart';
import 'package:e_commerce/data/repositories/products/product_repository.dart';
import 'package:e_commerce/features/personalization/controllers/address_controller.dart';
import 'package:e_commerce/features/shop/controllers/category_controller.dart';
import 'package:e_commerce/features/shop/controllers/product/checkout_controller.dart';
import 'package:e_commerce/features/shop/controllers/product/product_controller.dart';
import 'package:e_commerce/features/shop/controllers/product/variation_controller.dart';
import 'package:e_commerce/features/shop/controllers/shipping_controller.dart';
import 'package:e_commerce/utils/helpers/network_manager.dart';
import 'package:get/get.dart';

class GeneralBindings extends Bindings {
  @override
  void dependencies() {
    // Many screens use them. Without permanent, GetX deletes them with the screen that was open when
    // they were created, and the product page fails.
    Get.put(ProductRepository(), permanent: true);
    Get.put(OrderRepository(), permanent: true);
    Get.put(ProductController(), permanent: true);
    Get.put(NetworkManager());
    Get.put(VariationController());
    Get.put(CategoryController());
    Get.put(AddressController());
    Get.put(CheckoutController());
    Get.lazyPut(() => ShippingController(), fenix: true); // Downloads the prices when they are needed
  }
}
