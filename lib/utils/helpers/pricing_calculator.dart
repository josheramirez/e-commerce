import 'package:e_commerce/features/personalization/models/address_model.dart';
import 'package:e_commerce/features/shop/models/shipping_rates.dart';
import 'package:get/get.dart';

class PricingCalculator {
  /// These values are used until the ones of the panel are downloaded
  static final Rx<ShippingRates> shippingRates = const ShippingRates().obs;

  /// Null if the address is missing or doesn't have a valid region and commune
  static double? shippingCost(double subtotal, AddressModel address) => shippingRates.value.costFor(address, subtotal);

  static double tax(double subtotal) => 0; // The prices already include it

  static double total(double subtotal, AddressModel address) =>
      subtotal + tax(subtotal) + (shippingCost(subtotal, address) ?? 0);
}
