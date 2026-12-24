import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_commerce/dummy_data.dart';
import 'package:e_commerce/features/personalization/models/address_model.dart';
import 'package:e_commerce/features/shop/models/product_model.dart';
import 'package:flutter_test/flutter_test.dart';

/// Firestore returns the dates as Timestamp
Map<String, dynamic> stored(Map<String, dynamic> json) => {
  for (final entry in json.entries)
    entry.key: entry.value is DateTime ? Timestamp.fromDate(entry.value) : entry.value,
};

void main() {
  test('products are read with the same data they were saved with', () {
    for (final product in DummyData.products) {
      final json = product.toJson();
      expect(ProductModel.fromMap(product.id, stored(json)).toJson(), {
        ...json,
        'sku': json['sku'] ?? '',
        'description': json['description'] ?? '',
      });
    }
  });

  test('a product with missing fields can be read', () {
    final product = ProductModel.fromMap('x', {'title': 'Nuevo', 'price': 1000});
    expect(product.price, 1000);
    expect(product.images, isEmpty);
    expect(product.brand?.id, '');
  });

  test('addresses keep the phone and the city, also the ones saved by older versions', () {
    final address = AddressModel(
      id: '1', name: 'Casa', phoneNumber: '+56911111111', street: 'Calle 1', city: 'Santiago',
      state: 'RM', postalCode: '1', country: 'Chile', selectedAddress: true,
    );
    final read = AddressModel.fromMap(stored(address.toJson()));
    expect([read.phoneNumber, read.city, read.selectedAddress], ['+56911111111', 'Santiago', true]);

    final old = AddressModel.fromMap({'PhoneNumbe': '123', 'city': 'Copiapo'});
    expect([old.phoneNumber, old.city], ['123', 'Copiapo']);
  });
}
