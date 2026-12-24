import 'package:e_commerce/data/repositories/brands/brands_repository.dart';
import 'package:e_commerce/data/repositories/products/product_repository.dart';
import 'package:e_commerce/features/shop/models/brand_model.dart';
import 'package:e_commerce/features/shop/models/product_model.dart';
import 'package:e_commerce/utils/constants/loaders.dart';
import 'package:get/get.dart';

class BrandController extends GetxController{
  static BrandController get instance => Get.find();

  RxBool isLoading = true.obs;
  final RxList<BrandModel> allBrands = <BrandModel>[].obs;
  final RxList<BrandModel> featuredBrands = <BrandModel>[].obs;

  final brandRepository = Get.put(BrandRepository());
  @override
  void onInit(){
    getFeaturedBrands();
    super.onInit();
  }
  // Load Brands
  Future<void> getFeaturedBrands() async {
    try {
      isLoading.value = true;
      allBrands.assignAll(await brandRepository.getAllBrands());
      featuredBrands.assignAll(allBrands.where((brand) => brand.isFeatured ?? false).take(4));
    } catch (e) {
      Loaders.errorSnackBar(title: 'Ocurrió un problema', message: e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  Future<List<BrandModel>> getBrandsForCategory(String categoryId) async {
    try {
      return await brandRepository.getBrandsForCategory(categoryId);
    } catch (e) {
      Loaders.errorSnackBar(title: 'Ocurrió un problema', message: e.toString());
      return [];
    }
  }

  /// [limit] -1 means all of them
  Future<List<ProductModel>> getBrandProducts({required String brandId, int limit = -1}) async {
    try {
      return await ProductRepository.instance.getProductsForBrand(brandId: brandId, limit: limit);
    } catch (e) {
      Loaders.errorSnackBar(title: 'Ocurrió un problema', message: e.toString());
      return [];
    }
  }
}
