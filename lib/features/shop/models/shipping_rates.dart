import 'dart:math';

import 'package:e_commerce/features/personalization/models/address_model.dart';
import 'package:e_commerce/features/shop/models/cart_item_model.dart';
import 'package:e_commerce/utils/constants/chile.dart';

/// The prices of the orders up to a weight in grams
typedef ShippingTier = ({double upTo, double cost, Map<String, double> regions, Map<String, double> communes});

/// Shipping prices set in the panel (Settings/store). The server has the same calculation in functions/shipping.js
class ShippingRates {
  const ShippingRates({
    this.tiers = const [(upTo: _anyWeight, cost: _defaultCost, regions: {}, communes: {})],
    this.freeFrom = 0,
    this.defaultWeight = 300,
  });

  static const _anyWeight = 1e9;
  static const _defaultCost = 5000.0;

  /// From the lightest
  final List<ShippingTier> tiers;

  /// Subtotal from which the shipping is free. 0 means never.
  final double freeFrom;

  /// Grams of the products without their own weight
  final double defaultWeight;

  factory ShippingRates.fromMap(Map<String, dynamic> data) {
    final saved = data['shippingTiers'];
    final tiers = <ShippingTier>[
      if (saved is List)
        for (final tier in saved)
          if (tier is Map)
            if ((_price(tier['upTo']), _price(tier['cost'])) case (final upTo?, final cost?) when upTo > 0)
              (upTo: upTo, cost: cost, regions: _prices(tier['regions']), communes: _prices(tier['communes'])),
    ]..sort((a, b) => a.upTo.compareTo(b.upTo));
    final weight = _price(data['defaultWeight']) ?? 0;
    return ShippingRates(
      // The settings saved before have only one price, for any weight
      tiers: tiers.isNotEmpty ? tiers : [(
        upTo: _anyWeight,
        cost: _price(data['shippingCost']) ?? _defaultCost,
        regions: _prices(data['shippingRegions']),
        communes: _prices(data['shippingCommunes']),
      )],
      freeFrom: _price(data['freeShippingFrom']) ?? 0,
      defaultWeight: weight > 0 ? weight : 300,
    );
  }

  static double? _price(dynamic value) => value is num && value >= 0 ? value.toDouble() : null;

  static Map<String, double> _prices(dynamic values) => {
    if (values is Map)
      for (final entry in values.entries)
        if (_price(entry.value) case final price?) '${entry.key}': price,
  };

  /// Grams of the products of the cart
  int weightOf(Iterable<CartItemModel> items) =>
      items.fold(0, (sum, item) => sum + (item.weight > 0 ? item.weight : defaultWeight).round() * item.quantity);

  /// An order heavier than the last tier is charged as several packages.
  /// Null if the address doesn't have a region and commune of the list.
  double? costFor(AddressModel address, double subtotal, int weight) {
    if (!(chileRegions[address.state]?.contains(address.city) ?? false)) return null;
    if (freeFrom > 0 && subtotal >= freeFrom) return 0;
    double price(ShippingTier tier) => tier.communes[address.city] ?? tier.regions[address.state] ?? tier.cost;
    final last = tiers.last;
    final fullPackages = max(0, (weight / last.upTo).ceil() - 1);
    final rest = weight - fullPackages * last.upTo;
    return fullPackages * price(last) + price(tiers.firstWhere((tier) => rest <= tier.upTo));
  }
}
