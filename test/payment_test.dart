import 'package:e_commerce/data/repositories/order/order_repository.dart';
import 'package:e_commerce/features/shop/models/order_model.dart';
import 'package:e_commerce/features/shop/screens/payment/payment.dart';
import 'package:e_commerce/utils/constants/enums.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

class FakeOrders extends OrderRepository {
  PaymentInfo? answer = (status: PaymentStatus.waiting, checkoutUrl: Uri.parse('https://www.mercadopago.cl/pay'));
  int started = 0, checked = 0;

  PaymentInfo _reply() => answer ?? (throw 'Sin conexión');

  @override
  Future<PaymentInfo> startPayment(String orderId) async {
    started++;
    return _reply();
  }

  @override
  Future<PaymentInfo> checkPayment(String orderId) async {
    checked++;
    return _reply();
  }
}

void main() {
  late FakeOrders orders;
  final opened = <String>[];

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(const GetMaterialApp(home: PaymentScreen(orderId: '123', total: 24300)));
    await tester.pumpAndSettle();
  }

  setUp(() {
    Get.reset();
    opened.clear();
    orders = FakeOrders();
    Get.put<OrderRepository>(orders);
    // url_launcher without its plugins uses this channel
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/url_launcher'),
      (call) async {
        opened.add('${(call.arguments as Map)['url']}');
        return true;
      },
    );
  });

  testWidgets('pays, comes back and sees the payment', (tester) async {
    await open(tester);
    expect(find.text('\$24.300'), findsOneWidget);
    expect(find.text('Ya pagué'), findsNothing);
    await tester.tap(find.text('Pagar con Mercado Pago'));
    await tester.pumpAndSettle();
    expect(opened, ['https://www.mercadopago.cl/pay']);
    expect(find.text('No se pudo abrir Mercado Pago. Inténtalo de nuevo.'), findsNothing);

    orders.answer = (status: PaymentStatus.paid, checkoutUrl: null);
    for (final state in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused, AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(orders.checked, 1);
    expect(find.text('¡Pago recibido!'), findsOneWidget);
    expect(find.text('Pagar con Mercado Pago'), findsNothing);
  });

  testWidgets('a rejected payment can be tried again', (tester) async {
    orders.answer = (status: PaymentStatus.rejected, checkoutUrl: null);
    await open(tester);
    orders.answer = (status: PaymentStatus.waiting, checkoutUrl: Uri.parse('https://www.mercadopago.cl/2'));
    await tester.tap(find.text('Intentar de nuevo'));
    await tester.pumpAndSettle();
    expect(orders.started, 2);
    expect(find.text('Pagar con Mercado Pago'), findsOneWidget);
  });

  testWidgets('without connection it says so and can be tried again', (tester) async {
    orders.answer = null;
    await open(tester);
    expect(find.text('Sin conexión'), findsOneWidget);
    expect(find.text('Intentar de nuevo'), findsOneWidget);
  });

  test('only the pending orders without payment can be paid', () {
    bool canBePaid(OrderStatus status, PaymentStatus? payment) => OrderModel(
      id: '1', status: status, items: [], totalAmount: 1, orderDate: DateTime(2026), payment: payment,
    ).canBePaid;
    expect(canBePaid(OrderStatus.pending, PaymentStatus.waiting), isTrue);
    expect(canBePaid(OrderStatus.pending, PaymentStatus.paid), isFalse);
    expect(canBePaid(OrderStatus.pending, PaymentStatus.pending), isFalse);
    expect(canBePaid(OrderStatus.cancelled, PaymentStatus.waiting), isFalse);
    expect(canBePaid(OrderStatus.pending, null), isFalse); // Paid in another way
  });
}
