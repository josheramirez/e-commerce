import 'package:e_commerce/common/widgets/success_screen/success_screen.dart';
import 'package:e_commerce/data/repositories/authentication/authentication_repository.dart';
import 'package:e_commerce/data/repositories/order/order_repository.dart';
import 'package:e_commerce/features/personalization/controllers/address_controller.dart';
import 'package:e_commerce/features/shop/controllers/cart_controller.dart';
import 'package:e_commerce/features/shop/controllers/product/checkout_controller.dart';
import 'package:e_commerce/features/shop/models/order_model.dart';
import 'package:e_commerce/navigation_menu.dart';
import 'package:e_commerce/utils/constants/enums.dart';
import 'package:e_commerce/utils/constants/images.dart';
import 'package:e_commerce/utils/constants/loaders.dart';
import 'package:e_commerce/utils/popups/full_screen_loader.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_instance/get_instance.dart';
import 'package:get/state_manager.dart';

import '../../models/order_model.dart';

class OrderController extends GetxController {
  static OrderController get instance => Get.find();

  final cartController = CartController.instance;
  final addressController = AddressController.instance;
  final checkoutController = CheckoutController.instance;
  final orderRepository = Get.put(OrderRepository());

  Future<List<OrderModel>> fetchUserOrders() async {
    try {
      return await orderRepository.fetchUserOrders();
    } catch (e) {
      Loaders.warningSnackBar(title: 'Oh Snap', message: e.toString());
      return [];
    }
  }

  Future<void> processOrder(double totalAmount) async {
    final userId = AuthenticationRepository.instance.currentUser?.uid ?? '';
    if (userId.isEmpty) {
      Loaders.warningSnackBar(title: 'Inicia sesión', message: 'Debes iniciar sesión para hacer un pedido.');
      return;
    }
    if (addressController.selectedAddress.value.id.isEmpty) {
      Loaders.warningSnackBar(title: 'Falta la dirección', message: 'Selecciona una dirección de envío para continuar.');
      return;
    }

    FullScreenLoader.openLoadingDialog('Procesando tu orden', Images.pencilAnimation);
    try {
      final now = DateTime.now();
      await orderRepository.saveOrder(
        OrderModel(
          id: '${now.millisecondsSinceEpoch}',
          userId: userId,
          status: OrderStatus.pending,
          totalAmount: totalAmount,
          orderDate: now,
          paymentMethod: checkoutController.selectedPaymentMethod.value.name,
          address: addressController.selectedAddress.value,
          items: cartController.cartItems.toList(),
        ),
        userId,
      );
    } catch (e) {
      FullScreenLoader.stopLoading();
      Loaders.errorSnackBar(title: 'Oh Snap', message: e.toString());
      return;
    }

    FullScreenLoader.stopLoading();
    cartController.clearCart();
    Get.off(() => SuccessScreen(
      image: Images.orderCreatedIcon,
      title: 'Orden Realizada',
      subtitle: 'Envia tu comprobante de Pago por Wassap o Mail, para poder enviar tu Producto',
      onPress: () => Get.offAll(() => NavigationMenu()),
    ));
  }
}
