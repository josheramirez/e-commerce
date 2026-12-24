import 'package:e_commerce/dummy_data.dart';
import 'package:e_commerce/features/shop/controllers/store_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final products = DummyData.products;

  test('without filters every product is shown', () {
    expect(StoreController.filterProducts(products).length, products.length);
  });

  test('search ignores case and accents, and also matches the brand', () {
    final result = StoreController.filterProducts(products, search: ' WARHÁMMER ');
    expect(result, isNotEmpty);
    expect(result.any((p) => !p.title.toLowerCase().contains('warhammer')), isTrue);
  });

  test('category uses the product category and the linked products', () {
    final result = StoreController.filterProducts(products, categoryId: '1', linkedProductIds: {'0'});
    expect(result.any((p) => p.id == '0'), isTrue);
    expect(result.every((p) => p.categoryId == '1' || p.id == '0'), isTrue);
  });

  test('brand and offers filters combine', () {
    final result = StoreController.filterProducts(products, brandIds: {'1'}, onlyOffers: true);
    expect(result, isNotEmpty);
    expect(result.every((p) => p.brand!.id == '1' && StoreController.isOnSale(p)), isTrue);
  });

  test('sorts by the price shown on the card', () {
    final prices = StoreController.filterProducts(
      products,
      sort: StoreSort.lowestPrice,
    ).map(StoreController.currentPrice).toList();
    expect(prices, [...prices]..sort());
  });
}
