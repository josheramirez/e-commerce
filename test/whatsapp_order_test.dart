import 'package:e_commerce/data/services/WhatsAppUtil.dart';
import 'package:e_commerce/features/shop/models/cart_item_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the message has the code that the bot reads', () {
    // functions/whatsapp.test.js reads this same text
    expect(
      WhatApputil.orderMessage([
        CartItemModel(productId: '1', title: 'Gato', quantity: 2),
        CartItemModel(productId: '7', title: 'Llavero', variationId: 'a:b', quantity: 1, selectedVariation: {'Color': 'Rojo'}),
      ]),
      '¡Hola! Quiero hacer este pedido:\n\n• 2 x Gato\n• 1 x Llavero (Rojo)\n\nCódigo web: 1=2,7:a%3Ab=1',
    );
  });

  test('a big cart names only the first products, but the code has them all', () {
    final message = WhatApputil.orderMessage([for (var i = 0; i < 25; i++) CartItemModel(productId: '$i', title: 'P$i', quantity: 1)]);
    expect(message, contains('• y 5 productos más'));
    expect(message, contains('24=1'));
  });
}
