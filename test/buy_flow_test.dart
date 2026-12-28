import 'dart:io';

import 'package:e_commerce/data/repositories/adress/address_repository.dart';
import 'package:e_commerce/data/repositories/authentication/authentication_repository.dart';
import 'package:e_commerce/data/repositories/order/order_repository.dart';
import 'package:e_commerce/features/personalization/controllers/address_controller.dart';
import 'package:e_commerce/features/personalization/models/address_model.dart';
import 'package:e_commerce/features/shop/controllers/cart_controller.dart';
import 'package:e_commerce/features/shop/controllers/product/checkout_controller.dart';
import 'package:e_commerce/features/shop/controllers/product/variation_controller.dart';
import 'package:e_commerce/features/shop/controllers/shipping_controller.dart';
import 'package:e_commerce/features/shop/models/cart_item_model.dart';
import 'package:e_commerce/features/shop/models/order_model.dart';
import 'package:e_commerce/features/shop/models/shipping_rates.dart';
import 'package:e_commerce/features/shop/screens/cart/cart.dart';
import 'package:e_commerce/features/shop/screens/cart/widgets/shipping_estimate.dart';
import 'package:e_commerce/features/shop/screens/checkout/checkout.dart';
import 'package:e_commerce/features/shop/screens/order/order_created.dart';
import 'package:e_commerce/features/shop/screens/order/order_detail.dart';
import 'package:e_commerce/utils/constants/enums.dart';
import 'package:e_commerce/utils/helpers/pricing_calculator.dart';
import 'package:e_commerce/utils/theme/theme.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

class FakeAuth extends AuthenticationRepository {
  @override
  // ignore: must_call_super
  void onReady() {}

  @override
  User? get currentUser => null; // Visitor

  static bool guestsAllowed = true;

  @override
  Future<void> startGuestSession() async => guestsAllowed ? null : throw AuthenticationRepository.guestsNotAllowed;

  static bool loginAsked = false;

  @override
  void openWithLogin(Widget Function() screen) => loginAsked = true;
}

class FakeOrders extends OrderRepository {
  bool offline = false;

  @override
  Future<ShippingRates> fetchShippingRates() async => const ShippingRates();

  @override
  Future<String> fetchTransferInfo(String orderId) async => offline ? throw 'Sin conexión' : 'Banco X\nCuenta 123';
}

class TestCart extends CartController {
  @override
  void loadCartItems() {}

  @override
  void saveCartItems() {}
}

class TestAddresses extends AddressController {
  @override
  // ignore: must_call_super
  void onInit() => myFuture = Future.value([]);
}

class TestShipping extends ShippingController {
  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  void choose(String region, String commune) => place.value = AddressModel.fromMap({'State': region, 'City': commune});
}

void main() {
  late FakeOrders orders;
  String? copied;

  Future<void> open(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(400, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    setupFirebaseCoreMocks();
    await Firebase.initializeApp();
    // GetStorage saves in a folder that path_provider gives
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'), (_) async => Directory.systemTemp.createTempSync('buy_flow').path);
    Get.reset();
    PricingCalculator.shippingRates.value = const ShippingRates();
    Get.put<AuthenticationRepository>(FakeAuth());
    orders = Get.put<OrderRepository>(FakeOrders()) as FakeOrders;
    Get.put(AddressRepository());
    Get.put(VariationController());
    Get.put<AddressController>(TestAddresses());
    Get.put(CheckoutController());
    Get.put<ShippingController>(TestShipping());
    Get.put<CartController>(TestCart()).cartItems.add(CartItemModel(productId: '1', title: 'Reloj', price: 12000, quantity: 2));
    CartController.instance.updateCartTotals();
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    await tester.pumpWidget(GetMaterialApp(theme: AppTheme.lightTheme, home: screen));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('the cart shows the shipping of a commune, and a visitor goes on without logging in', (tester) async {
    await open(tester, const CartScreen());
    expect(find.text('Subtotal, sin envío'), findsOneWidget);
    expect(find.text('\$24.000'), findsNWidgets(2)); // The product and the subtotal

    await tester.tap(find.byType(ShippingEstimate));
    await tester.pumpAndSettle();
    for (final (label, option) in [('Región', 'Atacama'), ('Comuna', 'Copiapó')]) {
      await tester.tap(find.widgetWithText(DropdownButtonFormField<String>, label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(option).last);
      await tester.pumpAndSettle();
    }
    await ShippingController.instance.loadRates();
    await tester.pumpAndSettle();
    expect(find.textContaining('Envío a Copiapó', findRichText: true), findsWidgets);
    expect(find.text('Total con envío'), findsOneWidget);
    expect(find.text('\$29.000'), findsOneWidget);

    await tester.tap(find.text('Continuar compra'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1)); // The photos keep shining while they load
    expect(find.byType(CheckoutScreen), findsOneWidget);
    expect(find.text('Tu correo'), findsOneWidget);
    expect(find.text('Falta la comuna'), findsNothing); // The one chosen in the cart
    expect(find.textContaining('Confirmar pedido  \$29.000'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('if Firebase does not allow visitors, the checkout asks for the login', (tester) async {
    FakeAuth.guestsAllowed = false;
    addTearDown(() => FakeAuth.guestsAllowed = true);
    await open(tester, const CartScreen());
    await tester.tap(find.text('Continuar compra'));
    await tester.pump(const Duration(seconds: 1));
    expect(FakeAuth.loginAsked, isTrue);
    expect(find.byType(CheckoutScreen), findsNothing);
  });

  testWidgets('the checkout asks for the email and the address before ordering', (tester) async {
    await open(tester, const CheckoutScreen());
    expect(find.text('Usar'), findsNothing); // Coupon
    expect(find.text('Impuestos Adicionales'), findsNothing);
    await tester.tap(find.textContaining('Confirmar pedido'));
    await tester.pump();
    expect(find.text('Ingresa tu correo'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Correo'), 'ana@example.com');
    await tester.tap(find.textContaining('Confirmar pedido'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Falta la dirección'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 2));

    await tester.tap(find.text('Agregar dirección de entrega'));
    await tester.pumpAndSettle();
    expect(find.text('Nueva Dirección'), findsOneWidget);
  });

  testWidgets('a new order shows the account to pay it, and it can be copied', (tester) async {
    await open(tester, const OrderCreatedScreen(orderId: '77', total: 29000, email: 'ana@example.com', guest: true));
    expect(find.text('Banco X\nCuenta 123'), findsOneWidget);
    expect(find.textContaining('24 horas'), findsOneWidget);
    await tester.tap(find.text('Copiar monto'));
    expect(copied, '29000');
    await tester.tap(find.text('Copiar datos'));
    expect(copied, 'Banco X\nCuenta 123');
    await tester.pumpAndSettle(const Duration(seconds: 4));
  });

  testWidgets('only who bought without an account is invited to create one', (tester) async {
    FakeAuth.loginAsked = false;
    await open(tester, const OrderCreatedScreen(orderId: '77', total: 29000, guest: true));
    final button = find.text('Crear cuenta o iniciar sesión');
    await tester.ensureVisible(button);
    await tester.tap(button);
    expect(FakeAuth.loginAsked, isTrue);
    expect(tester.takeException(), isNull);

    await open(tester, OrderCreatedScreen(key: UniqueKey(), orderId: '77', total: 29000));
    expect(button, findsNothing);
  });

  OrderModel order(OrderStatus status, {DateTime? payBefore}) => OrderModel(
    id: '77', status: status, totalAmount: 29000, shippingCost: 5000, orderDate: DateTime(2026, 12, 28), payBefore: payBefore,
    paymentMethod: 'Transferencia', items: [CartItemModel(productId: '1', title: 'Reloj', price: 12000, quantity: 2)],
  );

  testWidgets('the detail of a pending order says until when to pay it', (tester) async {
    await open(tester, OrderDetailScreen(order: order(OrderStatus.pending, payBefore: DateTime(2026, 12, 29, 15, 30))));
    expect(find.textContaining('Transfiere antes del 29/12, 15:30.'), findsOneWidget);
    expect(find.text('Subtotal'), findsOneWidget);
  });

  testWidgets('an old pending order has no limit, and a paid one has nothing to pay', (tester) async {
    await open(tester, OrderDetailScreen(order: order(OrderStatus.pending)));
    expect(find.text('Datos para transferir'), findsOneWidget);
    expect(find.textContaining('24 horas'), findsNothing);
    await open(tester, OrderDetailScreen(key: UniqueKey(), order: order(OrderStatus.shipped)));
    expect(find.text('Datos para transferir'), findsNothing);
    expect(find.text('En camino'), findsOneWidget);
  });
}
