import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_commerce/data/repositories/firebase_call.dart';
import 'package:e_commerce/features/shop/models/brand_category_model.dart';
import 'package:e_commerce/features/shop/models/brand_model.dart';
import 'package:get/get.dart';

class BrandRepository extends GetxController {
  static BrandRepository get instance => Get.find();

  final _db = FirebaseFirestore.instance;

  late final _brands = CachedCall(() => firebaseCall(() async {
    final snapshot = await _db.collection('Brands').get();
    return snapshot.docs.map(BrandModel.fromSnapshot).toList();
  }));

  late final _brandCategories = CachedCall(() => firebaseCall(() async {
    final snapshot = await _db.collection('BrandCategory').get();
    return snapshot.docs.map(BrandCategoryModel.fromSnapshot).toList();
  }));

  Future<List<BrandModel>> getAllBrands() => _brands();

  Future<List<BrandModel>> getBrandsForCategory(String categoryId) async {
    final links = await _brandCategories();
    final ids = {
      for (final link in links)
        if (link.categoryId == categoryId) link.brandId,
    };
    return (await _brands()).where((brand) => ids.contains(brand.id)).take(2).toList();
  }
}
