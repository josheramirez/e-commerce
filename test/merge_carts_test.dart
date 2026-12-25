import 'package:e_commerce/utils/local_storage/storage_utility.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> item(String id, int quantity, [String variation = '']) =>
    {'productId': id, 'variationId': variation, 'quantity': quantity};

void main() {
  test('the cart of the visitor is added to the one of the account', () {
    expect(LocalStorage.mergeCarts([item('a', 1)], [item('b', 2)]), [item('a', 1), item('b', 2)]);
    expect(LocalStorage.mergeCarts([], [item('b', 2)]), [item('b', 2)]);
  });

  test('a product in both carts is kept once, with the highest quantity', () {
    expect(LocalStorage.mergeCarts([item('a', 3)], [item('a', 1)]), [item('a', 3)]);
    expect(LocalStorage.mergeCarts([item('a', 1)], [item('a', 4)]), [item('a', 4)]);
  });

  test('two variations of a product are different items', () {
    expect(LocalStorage.mergeCarts([item('a', 1, 'red')], [item('a', 1, 'blue')]).length, 2);
  });
}
