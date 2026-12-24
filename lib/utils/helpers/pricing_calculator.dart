import 'package:e_commerce/features/personalization/models/address_model.dart';
import 'package:e_commerce/features/shop/models/cart_item_model.dart';
import 'package:e_commerce/features/shop/models/shipping_rates.dart';
import 'package:get/get.dart';

class PricingCalculator {
  /// These values are used until the ones of the panel are downloaded
  static final Rx<ShippingRates> shippingRates = const ShippingRates().obs;

  static double subtotal(Iterable<CartItemModel> items) =>
      items.fold(0, (sum, item) => sum + item.price * item.quantity);

  /// Null if the address is missing or doesn't have a valid region and commune
  static double? shippingCost(Iterable<CartItemModel> items, AddressModel address) {
    final rates = shippingRates.value;
    return rates.costFor(address, subtotal(items), rates.weightOf(items));
  }

  static double tax(double subtotal) => 0; // The prices already include it

  static double total(Iterable<CartItemModel> items, AddressModel address) {
    final products = subtotal(items);
    return products + tax(products) + (shippingCost(items, address) ?? 0);
  }
}
