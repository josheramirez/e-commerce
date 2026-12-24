import 'package:e_commerce/data/repositories/categories/category_repository.dart';
import 'package:e_commerce/data/repositories/products/product_repository.dart';
import 'package:e_commerce/features/shop/models/category_model.dart';
import 'package:e_commerce/features/shop/models/product_model.dart';
import 'package:e_commerce/utils/constants/loaders.dart';
import 'package:get/get.dart';

class  CategoryController extends GetxController {
  static CategoryController get instance => Get.find();

  final isLoading = false.obs;
  final _categoryRepository = Get.put(CategoryRepository());
  RxList<CategoryModel> allCategories = <CategoryModel>[].obs;
  RxList<CategoryModel> featuredCategories = <CategoryModel>[].obs;

  @override
  void onInit(){
    fetchCategories();
    super.onInit();
  }

  Future<void> fetchCategories() async {
    try {
      isLoading.value = true;
      allCategories.assignAll(await _categoryRepository.getAllCategories());
      featuredCategories.assignAll(
        allCategories.where((category) => category.isFeatured && category.parentId.isEmpty && category.available),
      );
    } catch (e) {
      Loaders.errorSnackBar(title: 'Ocurrió un problema', message: e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  /// [limit] -1 means all of them
  Future<List<ProductModel>> getCategoryProducts({required String categoryId, int limit = 4}) async {
    try {
      return await ProductRepository.instance.getProductsForCategory(categoryId: categoryId, limit: limit);
    } catch (e) {
      Loaders.errorSnackBar(title: 'Ocurrió un problema', message: e.toString());
      return [];
    }
  }

  Future<List<CategoryModel>> getSubCategories(String categoryId) async {
    try {
      return await _categoryRepository.getSubCategories(categoryId);
    } catch (e) {
      Loaders.errorSnackBar(title: 'Ocurrió un problema', message: e.toString());
      return [];
    }
  }
}
