import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:e_commerce/data/repositories/authentication/authentication_repository.dart';
import 'package:e_commerce/features/shop/models/cart_item_model.dart';
import 'package:e_commerce/features/shop/models/order_model.dart';
import 'package:e_commerce/features/shop/models/shipping_rates.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

/// The real price, stock and weight of a product of the cart
typedef CurrentItem = ({String productId, String variationId, double price, int stock, int weight});

/// [checkoutUrl] is only given when the order can be paid
typedef PaymentInfo = ({PaymentStatus status, Uri? checkoutUrl});

/// The order was not created because a price or the stock changed
class CartChanged implements Exception {
  CartChanged(this.items);
  final List<CurrentItem> items;
}

class OrderRepository extends GetxController {
  static OrderRepository get instance => Get.find();

  /// False until the server can send emails (notifyOrder and notifyStatus, which need GMAIL_USER and GMAIL_APP_PASSWORD).
  /// When they are published, change it and the one of admin/js/pages/orders.js
  static const sendsEmails = false;

  /// The shipping prices set in the panel
  Future<ShippingRates> fetchShippingRates() async {
    final settings = await FirebaseFirestore.instance.doc('Settings/store').get();
    return ShippingRates.fromMap(settings.data() ?? const {});
  }

  // Get all the orders of the current user, the newest first
  Future<List<OrderModel>> fetchUserOrders() async {
    try {
      final userId = AuthenticationRepository.instance.currentUser!.uid;
      final result = await FirebaseFirestore.instance
          .collection('Users')
          .doc(userId)
          .collection('Orders')
          .orderBy('orderDate', descending: true)
          .get();
      return result.docs.map(OrderModel.fromSnapshot).toList();
    } catch (e) {
      debugPrint('Orders: $e');
      throw 'No se pudieron cargar tus pedidos. Inténtalo de nuevo.';
    }
  }

  /// Creates the order in the server (functions/index.js), which checks the prices and discounts the stock.
  /// Calling it again with the same [orderId] doesn't repeat the order. [email] is only for visitors without an account.
  Future<void> placeOrder({
    required String orderId,
    required String addressId,
    required String paymentMethod,
    required double expectedTotal,
    required List<CartItemModel> items,
    String? email,
  }) async {
    try {
      await FirebaseFunctions.instanceFor(region: 'southamerica-west1')
          .httpsCallable('placeOrder', options: HttpsCallableOptions(timeout: const Duration(seconds: 30)))
          .call<dynamic>({
            'orderId': orderId,
            'addressId': addressId,
            'paymentMethod': paymentMethod,
            'expectedTotal': expectedTotal,
            'email': email,
            'items': [
              for (final item in items)
                {'productId': item.productId, 'variationId': item.variationId, 'quantity': item.quantity},
            ],
          });
    } on FirebaseFunctionsException catch (e) {
      debugPrint('Place order: ${e.code} ${e.message}');
      final details = e.details;
      if (e.code == 'failed-precondition' && details is Map) {
        throw CartChanged([
          for (final item in details['items'] as List)
            (
              productId: item['productId'] as String,
              variationId: item['variationId'] as String,
              price: (item['price'] as num).toDouble(),
              stock: (item['stock'] as num).toInt(),
              weight: (item['weight'] as num? ?? 0).round(),
            ),
        ]);
      }
      // Only these messages are written for the customer
      if (const {'invalid-argument', 'unauthenticated'}.contains(e.code) ||
          (e.code == 'not-found' && addressMissing(e.message))) {
        throw e.message!;
      }
      throw 'No se pudo hacer el pedido. Inténtalo de nuevo.';
    } catch (e) {
      debugPrint('Place order: $e');
      throw 'No se pudo hacer el pedido. Inténtalo de nuevo.';
    }
  }

  /// Bank account to pay an order. Empty if the store hasn't written it.
  Future<String> fetchTransferInfo(String orderId) async {
    try {
      final result = await FirebaseFunctions.instanceFor(region: 'southamerica-west1')
          .httpsCallable('transferDetails', options: HttpsCallableOptions(timeout: const Duration(seconds: 30)))
          .call<dynamic>({'orderId': orderId});
      return '${result.data['info'] ?? ''}';
    } catch (e) {
      debugPrint('Transfer details: $e');
      throw 'No se pudieron cargar los datos para transferir. Tu pedido está guardado: inténtalo de nuevo.';
    }
  }

  /// Moves to the current account what was bought without one
  Future<void> claimGuestOrders(String guestToken) => FirebaseFunctions.instanceFor(region: 'southamerica-west1')
      .httpsCallable('claimGuestOrders', options: HttpsCallableOptions(timeout: const Duration(seconds: 20)))
      .call<dynamic>({'guestToken': guestToken});

  /// Prepares the payment of an order with Mercado Pago
  Future<PaymentInfo> startPayment(String orderId) => _payment('startPayment', orderId);

  /// Asks if an order was paid
  Future<PaymentInfo> checkPayment(String orderId) => _payment('checkPayment', orderId);

  Future<PaymentInfo> _payment(String function, String orderId) async {
    try {
      final result = await FirebaseFunctions.instanceFor(region: 'southamerica-west1')
          .httpsCallable(function, options: HttpsCallableOptions(timeout: const Duration(seconds: 30)))
          .call<dynamic>({'orderId': orderId});
      final url = Uri.tryParse('${result.data['checkoutUrl'] ?? ''}');
      return (
        status: PaymentStatus.fromName(result.data['status']),
        checkoutUrl: url != null && url.isScheme('https') ? url : null,
      );
    } catch (e) {
      debugPrint('$function: $e');
      if (e is FirebaseFunctionsException && const {'invalid-argument', 'unauthenticated'}.contains(e.code)) throw e.message!;
      throw 'No se pudo conectar con Mercado Pago. Tu pedido está guardado: inténtalo de nuevo.';
    }
  }

  // 'not-found' is also the code when the function is not published
  static bool addressMissing(String? message) => message?.contains('dirección') ?? false;
}
