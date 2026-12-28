import 'package:e_commerce/data/repositories/order/order_repository.dart';
import 'package:e_commerce/features/personalization/controllers/address_controller.dart';
import 'package:e_commerce/features/personalization/models/address_model.dart';
import 'package:e_commerce/utils/helpers/pricing_calculator.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

/// Shipping cost before having an address: only the commune is needed
class ShippingController extends GetxController {
  static ShippingController get instance => Get.find();

  static const _key = 'SHIPPING_PLACE';

  /// Region and commune chosen by the customer. Empty until they choose them.
  final Rx<AddressModel> place = AddressModel.empty().obs;

  /// False until the real prices are downloaded
  final ratesLoaded = false.obs;

  @override
  void onInit() {
    super.onInit();
    final saved = GetStorage().read<Map<String, dynamic>>(_key);
    if (saved != null) place.value = AddressModel.fromMap(saved);
    loadRates();
  }

  Future<void> loadRates() async {
    try {
      PricingCalculator.shippingRates.value = await Get.put(OrderRepository()).fetchShippingRates();
      ratesLoaded.value = true;
    } catch (e) {
      debugPrint('Shipping rates: $e'); // The server rejects a wrong total, and they are downloaded again
    }
  }

  /// The selected address or, without it, the chosen commune
  AddressModel get destination {
    final selected = AddressController.instance.selectedAddress.value;
    return selected.id.isNotEmpty ? selected : place.value;
  }

  void choose(String region, String commune) {
    place.value = AddressModel.fromMap({'State': region, 'City': commune});
    GetStorage().write(_key, {'State': region, 'City': commune});
  }
}
