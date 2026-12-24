import 'dart:math';

import 'package:e_commerce/features/shop/controllers/category_controller.dart';
import 'package:e_commerce/features/shop/controllers/product/product_controller.dart';
import 'package:e_commerce/features/shop/models/brand_model.dart';
import 'package:e_commerce/features/shop/models/product_model.dart';
import 'package:e_commerce/utils/constants/enums.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

enum StoreSort {
  name('Nombre'),
  lowestPrice('Menor precio'),
  highestPrice('Mayor precio'),
  offers('Ofertas primero');

  const StoreSort(this.label);
  final String label;
}

/// Search, filters and sorting for the Tienda screen.
class StoreController extends GetxController {
  static StoreController get instance => Get.find();

  final searchField = TextEditingController();
  final scrollController = ScrollController();

  final isLoading = true.obs;
  final searchText = ''.obs;
  final selectedCategoryId = ''.obs; // Empty means "Todos"
  final selectedBrandIds = <String>{}.obs;
  final onlyOffers = false.obs;
  final sort = StoreSort.name.obs;

  final visibleProducts = <ProductModel>[].obs;
  final brands = <BrandModel>[].obs;

  List<ProductModel> _allProducts = [];

  // Products linked to a category through ProductCategory, by category id
  final Map<String, Set<String>> _linkedProductIds = {};

  int get activeFilterCount =>
      selectedBrandIds.length + (onlyOffers.value ? 1 : 0) + (selectedCategoryId.value.isEmpty ? 0 : 1);

  @override
  void onReady() {
    super.onReady();
    loadProducts();
  }

  @override
  void onClose() {
    searchField.dispose();
    scrollController.dispose();
    super.onClose();
  }

  Future<void> loadProducts() async {
    isLoading.value = true;
    _allProducts = await ProductController.intance.getAllProducts();

    // Only offer brands that have at least one product
    final brandsById = <String, BrandModel>{
      for (final product in _allProducts)
        if (product.brand != null && product.brand!.id.isNotEmpty) product.brand!.id: product.brand!,
    };
    brands.assignAll(brandsById.values.toList()..sort((a, b) => a.name.compareTo(b.name)));

    _applyFilters();
    isLoading.value = false;
  }

  void search(String value) {
    searchText.value = value;
    _applyFilters();
  }

  Future<void> selectCategory(String categoryId) async {
    selectedCategoryId.value = categoryId;

    if (categoryId.isNotEmpty && !_linkedProductIds.containsKey(categoryId)) {
      final linked = await CategoryController.instance.getCategoryProducts(categoryId: categoryId, limit: -1);
      _linkedProductIds[categoryId] = linked.map((product) => product.id).toSet();
    }
    _applyFilters();
  }

  void toggleBrand(String brandId) {
    if (!selectedBrandIds.remove(brandId)) selectedBrandIds.add(brandId);
    _applyFilters();
  }

  void setOnlyOffers(bool value) {
    onlyOffers.value = value;
    _applyFilters();
  }

  void setSort(StoreSort value) {
    sort.value = value;
    _applyFilters();
  }

  /// Clears the bottom sheet filters, keeping the search.
  void clearSheetFilters() {
    selectedCategoryId.value = '';
    selectedBrandIds.clear();
    onlyOffers.value = false;
    _applyFilters();
  }

  void clearAll() {
    searchField.clear();
    searchText.value = '';
    clearSheetFilters();
  }

  void _applyFilters() {
    visibleProducts.assignAll(
      filterProducts(
        _allProducts,
        search: searchText.value,
        categoryId: selectedCategoryId.value,
        linkedProductIds: _linkedProductIds[selectedCategoryId.value] ?? const {},
        brandIds: selectedBrandIds,
        onlyOffers: onlyOffers.value,
        sort: sort.value,
      ),
    );
    // Show the new results from the top
    for (final position in scrollController.positions) {
      position.jumpTo(0);
    }
  }

  static List<ProductModel> filterProducts(
    List<ProductModel> products, {
    String search = '',
    String categoryId = '',
    Set<String> linkedProductIds = const {},
    Set<String> brandIds = const {},
    bool onlyOffers = false,
    StoreSort sort = StoreSort.name,
  }) {
    final words = _normalize(search).split(RegExp(r'\s+')).where((word) => word.isNotEmpty);

    final result = products.where((product) {
      if (categoryId.isNotEmpty && product.categoryId != categoryId && !linkedProductIds.contains(product.id)) {
        return false;
      }
      if (brandIds.isNotEmpty && !brandIds.contains(product.brand?.id)) return false;
      if (onlyOffers && !isOnSale(product)) return false;

      final text = _normalize('${product.title} ${product.brand?.name ?? ''}');
      return words.every(text.contains);
    }).toList();

    int byName(ProductModel a, ProductModel b) => _normalize(a.title).compareTo(_normalize(b.title));

    result.sort((a, b) {
      final order = switch (sort) {
        StoreSort.name => 0,
        StoreSort.lowestPrice => currentPrice(a).compareTo(currentPrice(b)),
        StoreSort.highestPrice => currentPrice(b).compareTo(currentPrice(a)),
        StoreSort.offers => (isOnSale(a) ? 0 : 1).compareTo(isOnSale(b) ? 0 : 1),
      };
      return order != 0 ? order : byName(a, b);
    });
    return result;
  }

  static bool _isReduced(double price, double salePrice) => salePrice > 0 && salePrice < price;

  static bool isOnSale(ProductModel product) =>
      _isReduced(product.price, product.salePrice) ||
      (product.productVariations ?? []).any((variation) => _isReduced(variation.price, variation.salePrice));

  /// The price shown on the card. For products with variations, the lowest one.
  static double currentPrice(ProductModel product) {
    final variations = product.productVariations ?? [];
    if (product.productType != ProductType.single.toString() && variations.isNotEmpty) {
      return variations.map((v) => v.salePrice > 0 ? v.salePrice : v.price).reduce(min);
    }
    return product.salePrice > 0 ? product.salePrice : product.price;
  }

  /// Lower case without accents, so "pokemon" finds "Pokémon".
  static String _normalize(String text) {
    const accents = {'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u', 'ü': 'u', 'ñ': 'n'};
    return text.trim().toLowerCase().replaceAllMapped(RegExp('[áéíóúüñ]'), (match) => accents[match[0]]!);
  }
}
