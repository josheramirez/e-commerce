import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_commerce/data/repositories/firebase_call.dart';
import 'package:e_commerce/features/shop/models/product_category_model.dart';
import 'package:e_commerce/features/shop/models/product_model.dart';
import 'package:get/get.dart';

/// The whole catalog is downloaded once and shared by all the screens. With a much bigger
/// catalog (thousands of products) this should be changed to queries by pages.
class ProductRepository extends GetxController {
  static ProductRepository get instance => Get.find();

  final _db = FirebaseFirestore.instance;

  late final _catalog = CachedCall(() => firebaseCall(() async {
    final snapshot = await _db.collection('Products').get();
    final products = snapshot.docs.map(ProductModel.fromSnapshot).toList();
    // The newest first
    final oldest = DateTime(0);
    return products..sort((a, b) => (b.date ?? oldest).compareTo(a.date ?? oldest));
  }));

  late final _productCategories = CachedCall(() => firebaseCall(() async {
    final snapshot = await _db.collection('ProductCategory').get();
    return snapshot.docs.map(ProductCategoryModel.fromSnapshot).toList();
  }));

  void refreshCatalog() => _catalog.clear();

  /// All the products, the newest first
  Future<List<ProductModel>> getAllProducts() async => [...await _catalog()];

  Future<List<ProductModel>> getFeaturedProducts({int limit = 6}) async =>
      (await _catalog()).where((product) => product.isFeatured ?? false).take(limit).toList();

  Future<List<ProductModel>> getLatestProducts({int limit = 10}) async => (await _catalog()).take(limit).toList();

  /// [limit] -1 means all of them
  Future<List<ProductModel>> getProductsForBrand({required String brandId, int limit = -1}) async =>
      _take((await _catalog()).where((product) => product.brand?.id == brandId), limit);

  Future<List<ProductModel>> getProductsForCategory({required String categoryId, int limit = 4}) async {
    final links = await _productCategories();
    final ids = {
      for (final link in links)
        if (link.categoryId == categoryId) link.productId,
    };
    return _take((await _catalog()).where((product) => ids.contains(product.id)), limit);
  }

  Future<List<ProductModel>> getFavoriteProducts(List<String> productIds) async =>
      (await _catalog()).where((product) => productIds.contains(product.id)).toList();

  List<ProductModel> _take(Iterable<ProductModel> products, int limit) =>
      (limit == -1 ? products : products.take(limit)).toList();
}
