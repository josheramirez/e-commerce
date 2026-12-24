import 'package:flutter/foundation.dart';
import 'package:e_commerce/data/repositories/banners/banner_repository.dart';
import 'package:e_commerce/features/shop/models/banner_model.dart';
import 'package:e_commerce/utils/constants/loaders.dart';
import 'package:get/get.dart';

class BannerController extends GetxController {
  
  final carouselCurrentIndex = 0.obs;
  final isLoading = true.obs;
  final news = <String>[].obs;
  final RxList<BannerModel> banners = <BannerModel>[].obs;
  final _bannerRepository = Get.put(BannerRepository());

  @override
  void onInit(){
    fetchBanners();
    fetchNews();
    super.onInit();
  }


  // Update Page Navigational Dots
  void updatePageIndicator(index){
    carouselCurrentIndex.value = index;
  }

  // Fetch Banners
  // Load category data
  Future<void> fetchBanners() async {
    try {
      isLoading.value = true;
      banners.assignAll(await _bannerRepository.getAllBanners());
    } catch (e) {
      Loaders.errorSnackBar(title: 'Ocurrió un problema', message: e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchNews() async {
    try {
      news.assignAll(await _bannerRepository.getNews());
    } catch (e) {
      debugPrint('News: $e'); // Without news, the bar is left empty
    }
  }
}
