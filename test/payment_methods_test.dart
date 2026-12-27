import 'package:e_commerce/features/shop/controllers/product/checkout_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  testWidgets('Mercado Pago is only offered when it works', (tester) async {
    final controller = Get.put(CheckoutController());
    await tester.pumpWidget(GetMaterialApp(
      home: Builder(
        builder: (context) => TextButton(onPressed: () => controller.selectPaymentMethod(context), child: const Text('open')),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Transferencia'), findsOneWidget);
    expect(find.text('Mercado Pago'), CheckoutController.showMercadoPago ? findsOneWidget : findsNothing);
  });
}
