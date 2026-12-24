import 'package:get/get.dart';

class PricingCalculator {
  /// Set by the owner in the panel (Settings/store). This value is used until it is downloaded.
  static final RxDouble shippingCost = 5000.0.obs;

  /// -- Calculate Price based on tax and shipping
  static double calculateTotalPrice(double productPrice, String location) {
  double taxRate = getTaxRateForLocation(location);
  double taxAmount = productPrice * taxRate;

  double shippingCost = getShippingCost(location);

  double totalPrice = productPrice + taxAmount + shippingCost;
  return totalPrice;
  }

  /// -- Calculate shipping cost
  static String calculateShippingCost(double productPrice, String location) {
  double shippingCost = getShippingCost(location);
  return shippingCost.toStringAsFixed(0);
  }
  /// -- Calculate tax
  static String calculateTax(double productPrice, String location) {
    double taxRate = getTaxRateForLocation(location);
    double taxAmount = productPrice * taxRate;
  return taxAmount.toStringAsFixed(0);
  }

  static double getTaxRateForLocation(String location) {
  // Lookup the tax rate for the given location from a tax rate database or API.
  // Return the appropriate tax rate.
  return 0.0; // Example tax rate of 10%
  }

  static double getShippingCost(String location) {
  // Lookup the shipping cost for the given location using a shipping rate API.
  // Calculate the shipping cost based on various factors like distance, weight, etc.
  return shippingCost.value;
  }

  /// -- Sum all cart values and return total amount
  // static double calculateCartTotal(CartModel cart) {
  //   return cart.items.map((e) => e.price).fold(0, (previousPrice, currentPrice) => previousPrice + (currentPrice ?? 0));
  // }
}