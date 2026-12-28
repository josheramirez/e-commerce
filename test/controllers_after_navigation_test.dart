import 'package:e_commerce/bindings/general_bindings.dart';
import 'package:e_commerce/data/repositories/authentication/authentication_repository.dart';
import 'package:e_commerce/data/repositories/order/order_repository.dart';
import 'package:e_commerce/data/repositories/products/product_repository.dart';
import 'package:e_commerce/features/shop/controllers/cart_controller.dart';
import 'package:e_commerce/features/shop/controllers/product/favorites_controller.dart';
import 'package:e_commerce/features/shop/controllers/product/product_controller.dart';
import 'package:e_commerce/features/shop/models/product_model.dart';
import 'package:e_commerce/features/shop/screens/product_details/product_detail.dart';
import 'package:e_commerce/utils/constants/enums.dart';
import 'package:e_commerce/utils/theme/theme.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

class FakeAuth extends AuthenticationRepository {
  @override
  // ignore: must_call_super
  void onReady() {}

  @override
  User? get currentUser => null; // Visitor
}

class TestCart extends CartController {
  @override
  void loadCartItems() {}

  @override
  void saveCartItems() {}
}

class TestFavorites extends FavoritesController {
  @override
  // ignore: must_call_super
  void onInit() {}
}

/// Uses the controller like HomeScreen, inside of its route
class FakeHome extends StatelessWidget {
  const FakeHome({super.key});

  @override
  Widget build(BuildContext context) {
    Get.put(ProductController());
    return const Scaffold(body: Text('Inicio'));
  }
}

void main() {
  testWidgets('a product opens after going back from a screen opened together with Inicio', (tester) async {
    setupFirebaseCoreMocks();
    await Firebase.initializeApp();
    Get.reset();
    Get.put<AuthenticationRepository>(FakeAuth());
    await tester.pumpWidget(GetMaterialApp(
      theme: AppTheme.lightTheme,
      initialBinding: GeneralBindings(),
      home: const Scaffold(),
    ));
    Get.put<CartController>(TestCart(), permanent: true);
    Get.put<FavoritesController>(TestFavorites(), permanent: true);
    Future<void> wait() async {
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
    }

    // Like "Ver mis pedidos" after buying, or the login
    Get.offAll(() => const FakeHome());
    Get.to(() => const Scaffold(body: Text('Mis Pedidos')));
    await wait();
    expect(find.text('Mis Pedidos'), findsOneWidget);
    Navigator.of(tester.element(find.text('Mis Pedidos'))).pop();
    await wait();
    expect(find.text('Inicio'), findsOneWidget);

    Get.to(() => ProductDetailScreen(
      product: ProductModel(id: 'a', title: 'Reloj', stock: 3, price: 1000, thumbnail: '', productType: ProductType.single.toString()),
    ));
    await wait();
    expect(tester.takeException(), isNull);
    expect(find.text('3 unidades'), findsOneWidget);
    expect(Get.isRegistered<ProductRepository>(), isTrue);
    expect(Get.isRegistered<OrderRepository>(), isTrue);
    await tester.pump(const Duration(seconds: 10)); // The messages of the requests without Firebase
    await tester.pump(const Duration(seconds: 10));
  });
}
