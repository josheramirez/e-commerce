import 'dart:convert';

import 'package:get_storage/get_storage.dart';

class LocalStorage {

  late final GetStorage _storage;

  // Singleton instance
  static LocalStorage? _instance;

  LocalStorage._internal();

  // True once init() has finished
  static bool isReady = false;

  factory LocalStorage.instance(){
    _instance ??= LocalStorage._internal();
    return _instance!;
  }

  static Future<void> init(String bucketName) async{
    await GetStorage.init(bucketName);
    _instance = LocalStorage._internal();
    _instance!._storage = GetStorage(bucketName);
    isReady = true;
  }

  static const String _guest = 'guest';

  /// Opens the storage of a user or, without [userId], the one of the visitors.
  /// What a visitor had in the cart and the favorites goes to the account when they log in.
  static Future<void> initFor(String? userId) async {
    await GetStorage.init(_guest);
    await init(userId ?? _guest);
    if (userId == null) return;

    final guest = GetStorage(_guest);
    final storage = _instance!._storage;

    final cart = guest.read<List<dynamic>>('cartItems') ?? [];
    if (cart.isNotEmpty) {
      await storage.write('cartItems', mergeCarts(storage.read<List<dynamic>>('cartItems') ?? [], cart));
    }
    final favorites = guest.read<String>('favorites');
    if (favorites != null) {
      final saved = storage.read<String>('favorites');
      await storage.write('favorites', jsonEncode(<String, dynamic>{if (saved != null) ...jsonDecode(saved), ...jsonDecode(favorites)}));
    }
    await guest.erase();
  }

  /// A product that is in both carts is kept once, with the highest quantity
  static List<dynamic> mergeCarts(List<dynamic> saved, List<dynamic> added) {
    String key(dynamic item) => '${item['productId']}/${item['variationId']}';
    final items = {for (final item in saved) key(item): item};
    for (final item in added) {
      final current = items[key(item)];
      if (current == null || item['quantity'] > current['quantity']) items[key(item)] = item;
    }
    return items.values.toList();
  }

  // Generic method to save data
  Future<void> saveData<T>(String key, T value) async{
    await _storage.write(key, value);
  }

  // Generic method to read data
  T? readData<T>(String key){
    return _storage.read<T>(key);
  }

  // Generic method to remove data
  Future<void> removeData(String key) async{
    await _storage.remove(key);
  }

  // Clear all data in storage
  Future<void> clearAll() async{
    await _storage.erase();
  }
}