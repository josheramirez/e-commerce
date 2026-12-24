import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_commerce/data/repositories/firebase_call.dart';
import 'package:e_commerce/features/shop/models/category_model.dart';
import 'package:get/get.dart';

class CategoryRepository extends GetxController {
  static CategoryRepository get instance => Get.find();

  final _db = FirebaseFirestore.instance;

  late final _categories = CachedCall(() => firebaseCall(() async {
    final snapshot = await _db.collection('Categories').get();
    return snapshot.docs.map(CategoryModel.fromSnapshot).toList()..sort((a, b) => a.order.compareTo(b.order));
  }));

  Future<List<CategoryModel>> getAllCategories() => _categories();

  Future<List<CategoryModel>> getSubCategories(String categoryId) async =>
      (await _categories()).where((category) => category.parentId == categoryId).toList();
}
