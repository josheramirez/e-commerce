import 'package:e_commerce/features/personalization/models/address_model.dart';
import 'package:e_commerce/utils/constants/chile.dart';

/// Shipping prices set in the panel (Settings/store). The server has the same calculation in functions/shipping.js
class ShippingRates {
  const ShippingRates({this.general = 5000, this.freeFrom = 0, this.regions = const {}, this.communes = const {}});

  /// For the regions without their own price
  final double general;

  /// Subtotal from which the shipping is free. 0 means never.
  final double freeFrom;
  final Map<String, double> regions;
  final Map<String, double> communes;

  factory ShippingRates.fromMap(Map<String, dynamic> data) => ShippingRates(
    general: _price(data['shippingCost']) ?? 5000,
    freeFrom: _price(data['freeShippingFrom']) ?? 0,
    regions: _prices(data['shippingRegions']),
    communes: _prices(data['shippingCommunes']),
  );

  static double? _price(dynamic value) => value is num && value >= 0 ? value.toDouble() : null;

  static Map<String, double> _prices(dynamic values) => {
    if (values is Map)
      for (final entry in values.entries)
        if (_price(entry.value) case final price?) '${entry.key}': price,
  };

  /// Null if the address doesn't have a region and commune of the list
  double? costFor(AddressModel address, double subtotal) {
    if (!(chileRegions[address.state]?.contains(address.city) ?? false)) return null;
    if (freeFrom > 0 && subtotal >= freeFrom) return 0;
    return communes[address.city] ?? regions[address.state] ?? general;
  }
}
