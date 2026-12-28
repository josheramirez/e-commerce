import 'package:e_commerce/features/shop/controllers/cart_controller.dart';
import 'package:e_commerce/features/shop/controllers/product/variation_controller.dart';
import 'package:e_commerce/features/shop/models/cart_item_model.dart';
import 'package:e_commerce/features/shop/models/product_model.dart';
import 'package:e_commerce/features/shop/models/product_variation_model.dart';
import 'package:e_commerce/features/shop/screens/product_details/widgets/bottom_add_to_card_widget.dart';
import 'package:e_commerce/utils/constants/enums.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

class TestCart extends CartController {
  int? stock;

  @override
  void loadCartItems() {}

  @override
  void saveCartItems() {}

  @override
  Future<int?> currentStock(CartItemModel item) async => stock;
}

void main() {
  late TestCart cart;

  Future<void> open(WidgetTester tester, Widget child) async {
    Get.reset();
    Get.put(VariationController());
    cart = Get.put<CartController>(TestCart()) as TestCart;
    await tester.pumpWidget(GetMaterialApp(home: Scaffold(body: const SizedBox(), bottomNavigationBar: child)));
  }

  ProductModel single(int stock) =>
      ProductModel(id: 'a', title: 'Reloj', stock: stock, price: 1000, thumbnail: '', productType: ProductType.single.toString());

  testWidgets('the quantity of a product stops at its stock', (tester) async {
    await open(tester, Builder(builder: (_) => BottomAddToCard(product: single(3))));
    for (var i = 0; i < 6; i++) {
      await tester.tap(find.byIcon(Iconsax.add_copy));
      await tester.pump();
    }
    expect(cart.productQuantityInCart.value, 3);
    await tester.tap(find.byIcon(Iconsax.minus_copy));
    await tester.pump();
    expect(cart.productQuantityInCart.value, 2);
  });

  testWidgets('the stock is the one of the chosen variation', (tester) async {
    await open(tester, const SizedBox());
    ProductVariationModel variation(String id, int stock) => ProductVariationModel(id: id, stock: stock, attributeValues: {'Color': id});
    ProductModel variable(List<ProductVariationModel> variations) => ProductModel(
      id: 'b', title: 'Polera', stock: 99, price: 1000, thumbnail: '', productType: ProductType.variable.toString(), productVariations: variations);
    final product = variable([variation('Rojo', 2), variation('Azul', 5)]);
    expect(cart.availableStock(product), 7);
    cart.cartItems.add(CartItemModel(productId: 'b', variationId: 'Rojo', quantity: 4)); // The stock went down after adding it
    VariationController.instance.onAttributeSelected(product, 'Color', 'Rojo');
    expect(cart.availableStock(product), 2);
    expect(cart.productQuantityInCart.value, 2);
    expect(VariationController.instance.variationStockStatus.value, '2 unidades');
    // The variation chosen in another product doesn't count
    expect(cart.availableStock(variable([variation('Rojo', 8)])), 8);
  });

  testWidgets('the buttons of the cards and the cart stop at the stock', (tester) async {
    await open(tester, const SizedBox());
    CartItemModel item() => CartItemModel(productId: 'a', quantity: 1);
    cart.stock = 2;
    for (var i = 0; i < 4; i++) {
      await cart.addOneToCart(item());
    }
    expect(cart.cartItems.single.quantity, 2);
    await tester.pump();
    expect(find.text('Stock disponible: 2 unidades'), findsOneWidget);

    cart.clearCart();
    cart.stock = 0;
    await cart.addOneToCart(item());
    expect(cart.cartItems, isEmpty);
    cart.stock = null; // Unknown: the server checks it
    await cart.addOneToCart(item());
    expect(cart.cartItems.single.quantity, 1);
    await tester.pumpAndSettle(const Duration(seconds: 4));
  });

  test('the stock is written in words', () {
    expect([0, 1, 5].map(ProductModel.stockLabel), ['Sin stock', '1 unidad', '5 unidades']);
  });
}
