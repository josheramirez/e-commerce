import 'dart:math';

import 'package:e_commerce/features/shop/controllers/product/variation_controller.dart';
import 'package:e_commerce/features/shop/screens/cart/widgets/added_to_cart_sheet.dart';
import 'package:e_commerce/data/repositories/order/order_repository.dart';
import 'package:e_commerce/data/repositories/products/product_repository.dart';
import 'package:e_commerce/features/shop/models/cart_item_model.dart';
import 'package:e_commerce/features/shop/models/product_model.dart';
import 'package:e_commerce/features/shop/models/product_variation_model.dart';
import 'package:e_commerce/utils/constants/enums.dart';
import 'package:e_commerce/utils/constants/loaders.dart';
import 'package:e_commerce/utils/local_storage/storage_utility.dart';
import 'package:get/get.dart';

class CartController extends GetxController {
  static CartController get instance => Get.find();

  RxInt numberOfCartItems = 0.obs;
  RxDouble totalCartPrice = 0.0.obs;
  RxInt productQuantityInCart = 1.obs;
  RxList<CartItemModel> cartItems = <CartItemModel>[].obs;

  final variationController = VariationController.instance;

  CartController(){
    loadCartItems();
  }

  // Add items in the cart
  void addToCart(ProductModel product){
    // Quantity Check
    if (productQuantityInCart.value < 1) {
      Loaders.customToast(message: 'Selecciona la cantidad');
      return;
    }

    // Variation Selected?
    if (product.productType == ProductType.variable.toString() && _chosenVariation(product) == null) {
      Loaders.customToast(message: 'Selecciona una variante');
      return;
    }

    // Out of Stock Status
    if (product.productType == ProductType.variable.toString()) {
      if(variationController.selectedVariation.value.stock < 1){
        Loaders.warningSnackBar(title: 'Sin stock', message: 'Esta Variante no tiene Stock');
        return;
      }
    }else{
      if (product.stock < 1) {
        Loaders.warningSnackBar(title: 'Sin stock', message: 'El Producto seleccionado no tiene Stock');
        return;
      }
    }

    final stock = availableStock(product);
    if (productQuantityInCart.value > stock) {
      Loaders.warningSnackBar(title: 'Stock insuficiente', message: 'Stock disponible: ${ProductModel.stockLabel(stock)}.');
      return;
    }

    // Convert the ProductModel to a CartItemModel with the given quantity
    final selectedCartItem = convertToCartItem(product, productQuantityInCart.value);

    // Check if already added in the Cart
    int index = cartItems.indexWhere((cartItem) => cartItem.productId == selectedCartItem.productId && cartItem.variationId == selectedCartItem.variationId);

    if(index >= 0){
      // This quantity is already addes or Updated/Removed from the design (Cart)(-)
      cartItems[index].quantity = selectedCartItem.quantity;
      cartItems[index].weight = selectedCartItem.weight;
    }else{
      cartItems.add(selectedCartItem);
    }
  
    updateCart();
    Get.bottomSheet(AddedToCartSheet(item: selectedCartItem));
  }

  /// Adds one unit, if there is stock for it
  Future<void> addOneToCart(CartItemModel item) async {
    final stock = await currentStock(item);
    int index = cartItems.indexWhere((cartItem) => cartItem.productId == item.productId && cartItem.variationId == item.variationId);
    
    if (stock != null && (index >= 0 ? cartItems[index].quantity : 0) >= stock) {
      Loaders.customToast(message: stock < 1 ? 'Sin stock' : 'Stock disponible: ${ProductModel.stockLabel(stock)}');
      return;
    }

    if(index >= 0){
      cartItems[index].quantity += 1;
    }else{
      cartItems.add(item);
    }
    updateCart();
  }

  /// Stock of an item in the catalog. Null if it is not known: the server checks it when ordering.
  Future<int?> currentStock(CartItemModel item) async {
    try {
      final products = await ProductRepository.instance.getAllProducts();
      final product = products.firstWhereOrNull((product) => product.id == item.productId);
      if (item.variationId.isEmpty) return product?.stock;
      return product?.productVariations?.firstWhereOrNull((variation) => variation.id == item.variationId)?.stock;
    } catch (_) {
      return null;
    }
  }

  void removeOneFromCart(CartItemModel item) {
    int index = cartItems.indexWhere((cartItem) => cartItem.productId == item.productId && cartItem.variationId == item.variationId);
    
    if(index >= 0){
      if(cartItems[index].quantity > 1){
        cartItems[index].quantity -= 1;
      }else{
        // Show dialog before completely removing
        cartItems[index].quantity == 1 ? removeFromCartDialog(index) : cartItems.removeAt(index);
      }
      updateCart();
    }
  }

  void removeFromCartDialog(int index) {
    Get.defaultDialog(
      title : 'Eliminar Productos',
      middleText: 'Estas seguro de quitar este producto?',
      onConfirm: (){
        cartItems.removeAt(index);
        updateCart();
        Loaders.customToast(message: 'Producto removido del Carro.');
        Get.back();
      },
      onCancel: () => () => Get.back(),
    );
  }

  // Quantity shown in the product: the one in the cart (if there is still stock), or 1 to add it for the first time
  void updateAlreadyAddedProductCount(ProductModel product) =>
      productQuantityInCart.value = max(1, min(_quantityInCart(product), availableStock(product)));

  /// Null until one is chosen. The selected one may still be of the product that was seen before.
  ProductVariationModel? _chosenVariation(ProductModel product) {
    final selected = variationController.selectedVariation.value;
    return (product.productVariations ?? []).contains(selected) ? selected : null;
  }

  /// Units that can be bought: the ones of the chosen variation, or of all of them until one is chosen
  int availableStock(ProductModel product) => _chosenVariation(product)?.stock ?? product.totalStock;

  int _quantityInCart(ProductModel product) => product.productType == ProductType.single.toString()
      ? getProductQuantityInCart(product.id)
      : getVariationQuantityInCart(product.id, _chosenVariation(product)?.id ?? '');

  /// To say that the button changes the quantity instead of adding
  bool isInCart(ProductModel product) => _quantityInCart(product) > 0;

  // This function convert a ProductModel to a CartItemModel
  CartItemModel convertToCartItem(ProductModel product, int quantity){
    if (product.productType == ProductType.single.toString()) {
      // Reset Variationn in case of single product type
      variationController.resetSelectedAttributes();
    }

    final variation = variationController.selectedVariation.value;
    final isVariation = variation.id.isNotEmpty;
    final price = isVariation
      ? variation.salePrice > 0.0
        ? variation.salePrice
        : variation.price
      : product.salePrice > 0.0
        ? product.salePrice
        : product.price;

    return CartItemModel(
      productId: product.id,
      title: product.title,
      price: price,
      quantity: quantity,
      weight: product.weight,
      variationId: variation.id,
      image: isVariation ? variation.image : product.thumbnail,
      brandName: product.brand != null ? product.brand!.name : '',
      selectedVariation: isVariation ? variation.attributeValues : null,
    );
  }

  /// Corrects the cart with the prices, stock and weights of the server
  void applyCurrentItems(List<CurrentItem> currentItems) {
    for (final current in currentItems) {
      for (final item in cartItems) {
        if (item.productId != current.productId || item.variationId != current.variationId) continue;
        item.price = current.price;
        item.weight = current.weight;
        if (item.quantity > current.stock) item.quantity = current.stock;
      }
    }
    cartItems.removeWhere((item) => item.quantity < 1);
    updateCart();
  }

  void updateCart() {
    updateCartTotals();
    saveCartItems();
    cartItems.refresh();
  }

  void updateCartTotals() {
    double calculatedTotalPrice = 0.0;
    int calculatedNoOfItems = 0;

    for(var item in cartItems){
      calculatedTotalPrice += (item.price) * item.quantity.toDouble();
      calculatedNoOfItems += item.quantity;
    }

    totalCartPrice.value = calculatedTotalPrice;
    numberOfCartItems.value = calculatedNoOfItems;
  }

  void saveCartItems() {
    final cartItemString = cartItems.map((item) => item.toJson()).toList();
    LocalStorage.instance().saveData('cartItems', cartItemString);
  }

  void loadCartItems() {
    final cartItemString = LocalStorage.instance().readData<List<dynamic>>('cartItems');
    // Without saved items it is emptied: it may have the ones of the previous user
    cartItems.assignAll(
      (cartItemString ?? []).map(
        (item) => CartItemModel.fromJson(item as Map<String, dynamic>),
      ),
    );
    updateCartTotals();
  }

  int getProductQuantityInCart(String productId) {
    final foundItem = cartItems
        .where((item) => item.productId == productId)
        .fold(0, (previousValue, element) => previousValue + element.quantity);
    return foundItem;
  }

  int getVariationQuantityInCart(String productId, String variationId) {
    final foundItem = cartItems.firstWhere(
      (item) => item.productId == productId && item.variationId == variationId,
      orElse: () => CartItemModel.empty(),
    );

    return foundItem.quantity;
  }

  void clearCart() {
    productQuantityInCart.value = 1;
    cartItems.clear();
    updateCart();
  }

}