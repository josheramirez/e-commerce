import 'package:flutter/foundation.dart';
import 'dart:convert';

import 'package:e_commerce/data/repositories/products/product_repository.dart';
import 'package:e_commerce/features/shop/models/product_model.dart';
import 'package:e_commerce/utils/constants/enums.dart';
import 'package:e_commerce/utils/constants/loaders.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:get/get.dart';
import 'package:get/get_instance/get_instance.dart';
import 'package:get/state_manager.dart';

class ProductController extends GetxController{
  static ProductController get intance => Get.find();

  final isLoading = true.obs;
  final productRepository = Get.put(ProductRepository());
  RxList<ProductModel> featuredProducts = <ProductModel>[].obs;
  final latestProducts = <ProductModel>[].obs;

  @override
  void onInit(){
    fetchFeaturedProducts();
    fetchLatestProducts();
    super.onInit();
  }

  /// Downloads the products again, because their stock changed
  void refreshProducts() {
    productRepository.refreshCatalog();
    fetchFeaturedProducts();
    fetchLatestProducts();
  }

  Future<List<ProductModel>> getAllProducts() async {
    try {
      return await productRepository.getAllProducts();
    } catch (e) {
      Loaders.errorSnackBar(title: 'Ocurrió un problema', message: e.toString());
      return [];
    }
  }

  // Popular products on Inicio
  Future<void> fetchFeaturedProducts() async {
    try {
      isLoading.value = true;
      featuredProducts.assignAll(await productRepository.getFeaturedProducts());
    } catch (e) {
      Loaders.errorSnackBar(title: 'Ocurrió un problema', message: e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  // Latest products added to the store, the newest first
  Future<void> fetchLatestProducts({int limit = 10}) async {
    try {
      latestProducts.assignAll(await productRepository.getLatestProducts(limit: limit));
    } catch (e) {
      debugPrint('Latest products: $e'); // The popular products already show the error
    }
  }



  Future<String> getUrlFromGs(String gsUrl) async {
  try {
    // Convert the gs:// link into a storage reference
    Reference ref = FirebaseStorage.instance.refFromURL(gsUrl);
    
    // Fetch the public HTTP download URL
    String downloadUrl = await ref.getDownloadURL();
    return downloadUrl;
  } catch (e) {
    return '';
  }
}

  String getProductPrice(ProductModel product){
    double smallestPrice = double.infinity;
    double largestPrice = 0;

    // If no variation exist, return the simple price or sale price
    if (product.productType == ProductType.single.toString()) {
      return (product.salePrice > 0 ? product.salePrice.toInt() : product.price.toInt()).toString();
    }else{
      // Calculate the smallest and largest prices among variations
      for(var variation in product.productVariations!){
        // Determine the price to consider (sale price if available, otherwise regular price)
        double priceToConsider =  variation.salePrice > 0 ? variation.salePrice : variation.price;

        // Update smallest and largestprice
        if (priceToConsider < smallestPrice) {
          smallestPrice = priceToConsider;
        }

        if (priceToConsider > largestPrice) {
          largestPrice = priceToConsider;
        }
      }

      // If smallest and largest price are the same, return a single price
      if(smallestPrice.isEqual(largestPrice)){
        return largestPrice.toInt().toString();
      }else { 
        // Otherwise return a price range
        return '${smallestPrice.toInt()} - \$${largestPrice.toInt()}';
      }
    }
    
  }

  String? calculateSalePercentage(double originalPrice, double? salePrice){
    if(salePrice == null || salePrice <= 0.0) return null;
    if(originalPrice <= 0) return null;

    double percentage = ((originalPrice - salePrice) / originalPrice) *100;
    return percentage.toStringAsFixed(0);
  }
}