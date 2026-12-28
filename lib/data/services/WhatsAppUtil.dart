import 'package:e_commerce/features/shop/models/cart_item_model.dart';
import 'package:url_launcher/url_launcher.dart';

class WhatApputil {
  /// Hidden until the bot answers in ordersPhone (SHARED_PHONE_ID, in functions/meta.js)
  static const showOrders = false;

  /// Number that receives the orders. To try another one: --dart-define=WHATSAPP_PHONE=...
  static const ordersPhone = String.fromEnvironment('WHATSAPP_PHONE', defaultValue: '56964117545');

  static const _maxTitles = 20;

  /// Message with the cart. The last line is the one that the bot reads (webItems, in functions/whatsapp.js);
  /// the prices are not sent, because the server calculates them.
  static String orderMessage(List<CartItemModel> items) {
    final titles = items.take(_maxTitles).map((item) {
      final options = (item.selectedVariation?.values ?? const []).join(', ');
      final title = '${item.title}${options.isEmpty ? '' : ' ($options)'}'.replaceAll(RegExp(r'\s+'), ' ').trim();
      return '• ${item.quantity} x ${title.length > 80 ? '${title.substring(0, 80)}…' : title}';
    });
    final code = items.map((item) {
      final id = [item.productId, if (item.variationId.isNotEmpty) item.variationId].map(Uri.encodeComponent).join(':');
      return '$id=${item.quantity}';
    }).join(',');
    return [
      '¡Hola! Quiero hacer este pedido:',
      '',
      ...titles,
      if (items.length > _maxTitles) '• y ${items.length - _maxTitles} productos más',
      '',
      'Código web: $code',
    ].join('\n');
  }

  /// Message to send the receipt of a transfer
  static String receiptMessage(String orderId, String total) => 'Hola, envío el comprobante de mi pedido $orderId por $total.';

  /// Opens the chat with the message written. Returns false if it could not be opened.
  static Future<bool> openWhatsApp({required String phoneNumber, required String message}) {
    final url = Uri.parse('https://wa.me/$phoneNumber?text=${Uri.encodeComponent(message)}');
    return launchUrl(url, mode: LaunchMode.externalApplication).catchError((_) => false);
  }
}
