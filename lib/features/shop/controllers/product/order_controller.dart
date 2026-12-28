import 'package:e_commerce/features/shop/screens/payment/payment.dart';
import 'package:e_commerce/features/shop/controllers/shipping_controller.dart';
import 'package:e_commerce/features/shop/screens/order/order_created.dart';
import 'package:e_commerce/data/repositories/authentication/authentication_repository.dart';
import 'package:e_commerce/data/repositories/order/order_repository.dart';
import 'package:e_commerce/data/repositories/products/product_repository.dart';
import 'package:e_commerce/features/personalization/controllers/address_controller.dart';
import 'package:e_commerce/features/shop/controllers/cart_controller.dart';
import 'package:e_commerce/features/shop/controllers/product/checkout_controller.dart';
import 'package:e_commerce/features/shop/models/order_model.dart';
import 'package:e_commerce/utils/constants/images.dart';
import 'package:e_commerce/utils/constants/loaders.dart';
import 'package:e_commerce/utils/helpers/pricing_calculator.dart';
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

  @override
  void onInit() {
    super.onInit();
    ShippingController.instance.loadRates();
  }

  Future<List<OrderModel>> fetchUserOrders() async {
    try {
      return await orderRepository.fetchUserOrders();
    } catch (e) {
      Loaders.warningSnackBar(title: 'Ocurrió un problema', message: e.toString());
      return [];
    }
  }

  /// The same id is used until the order is created, so trying again never repeats it
  String? _orderId;

  Future<void> processOrder(double totalAmount) async {
    final guest = AuthenticationRepository.instance.isGuest;
    // The error is shown under the field
    if (guest && !(checkoutController.emailFormKey.currentState?.validate() ?? false)) return;
    final email = guest ? checkoutController.email.text.trim() : null;
    final address = addressController.selectedAddress.value;
    final addressId = address.id;
    if (addressId.isEmpty) {
      Loaders.warningSnackBar(title: 'Falta la dirección', message: 'Agrega una dirección de entrega para continuar.');
      return;
    }

    if (PricingCalculator.shippingCost(cartController.cartItems, address) == null) {
      // Saved when the region and commune were written by hand
      addressController.openForm(address);
      Loaders.warningSnackBar(title: 'Completa tu dirección', message: 'Elige la región y la comuna para calcular el envío.');
      return;
    }

    final orderId = _orderId ??= '${DateTime.now().millisecondsSinceEpoch}';
    final paymentMethod = checkoutController.selectedPaymentMethod.value.name;
    FullScreenLoader.openLoadingDialog('Procesando tu pedido', Images.pencilAnimation);
    try {
      await orderRepository.placeOrder(
        orderId: orderId,
        addressId: addressId,
        paymentMethod: paymentMethod,
        expectedTotal: totalAmount,
        items: cartController.cartItems.toList(),
        email: email,
      );
    } on CartChanged catch (change) {
      await ShippingController.instance.loadRates();
      FullScreenLoader.stopLoading();
      _orderId = null;
      cartController.applyCurrentItems(change.items);
      Loaders.warningSnackBar(
        title: 'Tu carro cambió',
        message: 'Actualizamos los precios, el envío o las unidades disponibles. Revisa el total antes de continuar.',
      );
      return;
    } catch (e) {
      FullScreenLoader.stopLoading();
      Loaders.errorSnackBar(title: 'Error en el pedido', message: e.toString());
      return;
    }

    _orderId = null;
    ProductRepository.instance.refreshCatalog(); // The stock changed
    FullScreenLoader.stopLoading();
    cartController.clearCart();
    if (paymentMethod == 'Mercado Pago') {
      Get.off(() => PaymentScreen(orderId: orderId, total: totalAmount));
      return;
    }
    Get.off(() => OrderCreatedScreen(
      orderId: orderId,
      total: totalAmount,
      email: email ?? AuthenticationRepository.instance.currentUser?.email ?? '',
      guest: guest,
    ));
  }
}
