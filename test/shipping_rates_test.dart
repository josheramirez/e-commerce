import 'dart:convert';
import 'dart:io';

import 'package:e_commerce/features/personalization/models/address_model.dart';
import 'package:e_commerce/features/shop/models/cart_item_model.dart';
import 'package:e_commerce/features/shop/models/shipping_rates.dart';
import 'package:e_commerce/utils/constants/chile.dart';
import 'package:flutter_test/flutter_test.dart';

AddressModel address(String region, String commune) => AddressModel(
  id: '1', name: '', phoneNumber: '', street: '', city: commune, state: region, postalCode: '', country: 'Chile',
);

void main() {
  test('the app, the server and the panel have the same regions and communes', () {
    final panel = File('admin/js/chile.js').readAsStringSync();
    expect(jsonDecode(File('functions/chile.json').readAsStringSync()), chileRegions);
    expect(jsonDecode(panel.substring(panel.indexOf('{'), panel.lastIndexOf('}') + 1)), chileRegions);
  });

  // The same cases as functions/shipping.test.js
  test('price of the commune, the region or the general one', () {
    final rates = ShippingRates.fromMap({
      'shippingCost': 6000,
      'shippingRegions': {'Atacama': 3000},
      'shippingCommunes': {'Copiapó': 0},
      'freeShippingFrom': 50000,
    });
    expect(rates.costFor(address('Atacama', 'Copiapó'), 1000, 300), 0);
    expect(rates.costFor(address('Atacama', 'Vallenar'), 1000, 300), 3000);
    expect(rates.costFor(address('Metropolitana', 'Santiago'), 49999, 300), 6000);
    expect(rates.costFor(address('Metropolitana', 'Santiago'), 50000, 300), 0);
    expect(ShippingRates.fromMap({}).costFor(address('Maule', 'Talca'), 1000, 300), 5000);
    expect(ShippingRates.fromMap({'shippingCost': 'x', 'shippingRegions': {'Maule': -1}}).costFor(address('Maule', 'Talca'), 1000, 300), 5000);
  });

  test('without a valid commune there is no price', () {
    expect(const ShippingRates().costFor(address('', 'santiago'), 1000, 300), isNull);
    expect(const ShippingRates().costFor(address('Metropolitana', 'Copiapó'), 1000, 300), isNull);
  });

  test('price by weight', () {
    final rates = ShippingRates.fromMap({
      'shippingTiers': [
        {'upTo': 3000, 'cost': 5600, 'regions': {'Atacama': 4200}, 'communes': {}},
        {'upTo': 500, 'cost': 4300, 'regions': {'Atacama': 3100}, 'communes': {'Copiapó': 2000}},
      ],
    });
    final talca = address('Maule', 'Talca'), copiapo = address('Atacama', 'Copiapó');
    expect(rates.costFor(talca, 1000, 300), 4300);
    expect(rates.costFor(talca, 1000, 500), 4300);
    expect(rates.costFor(talca, 1000, 501), 5600);
    expect(rates.costFor(copiapo, 1000, 500), 2000);
    expect(rates.costFor(copiapo, 1000, 600), 4200); // This tier has no price for the commune
    expect(rates.costFor(talca, 1000, 3000), 5600);
    expect(rates.costFor(talca, 1000, 3300), 5600 + 4300); // Two packages
    expect(rates.costFor(talca, 1000, 6000), 5600 * 2);
  });

  test('weight of the cart', () {
    CartItemModel item(int weight, int quantity) => CartItemModel(productId: 'a', quantity: quantity, weight: weight);
    expect(ShippingRates.fromMap({}).weightOf([item(0, 2), item(1200, 1)]), 1800);
    expect(ShippingRates.fromMap({'defaultWeight': 250}).weightOf([item(0, 2)]), 500);
    expect(CartItemModel.fromJson(item(1200, 1).toJson()).weight, 1200);
  });
}
