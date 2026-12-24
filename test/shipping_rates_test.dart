import 'dart:convert';
import 'dart:io';

import 'package:e_commerce/features/personalization/models/address_model.dart';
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
    expect(rates.costFor(address('Atacama', 'Copiapó'), 1000), 0);
    expect(rates.costFor(address('Atacama', 'Vallenar'), 1000), 3000);
    expect(rates.costFor(address('Metropolitana', 'Santiago'), 49999), 6000);
    expect(rates.costFor(address('Metropolitana', 'Santiago'), 50000), 0);
    expect(ShippingRates.fromMap({}).costFor(address('Maule', 'Talca'), 1000), 5000);
    expect(ShippingRates.fromMap({'shippingCost': 'x', 'shippingRegions': {'Maule': -1}}).costFor(address('Maule', 'Talca'), 1000), 5000);
  });

  test('without a valid commune there is no price', () {
    expect(const ShippingRates().costFor(address('', 'santiago'), 1000), isNull);
    expect(const ShippingRates().costFor(address('Metropolitana', 'Copiapó'), 1000), isNull);
  });
}
