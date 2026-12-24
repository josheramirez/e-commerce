class CartItemModel{
  String productId;
  String title;
  double price;
  String? image;
  int quantity;

  /// Grams of one unit. 0 to use the normal weight of the settings.
  int weight;
  String variationId;
  String? brandName;
  Map<String, dynamic>? selectedVariation;

  CartItemModel({
    required this.productId,
    required this.quantity,
    this.variationId = '',
    this.image,
    this.price = 0.0,
    this.weight = 0,
    this.title = '',
    this.brandName,
    this.selectedVariation,
  });

  /// Empty Cart
  static CartItemModel empty() => CartItemModel(productId: '', quantity: 0);

  Map<String, dynamic> toJson(){
    return {
      'productId': productId,
      'title' : title,
      'price': price,
      'image': image,
      'quantity': quantity,
      'weight': weight,
      'variationId': variationId,
      'brandName': brandName,
      'selectedVariation': selectedVariation,
    };
  }

  /// The product photos are now WebP: carts and orders saved before have the old file name
  static String? _currentImage(String? image) => image != null && image.startsWith('assets/products/')
      ? image.replaceFirst(RegExp(r'\.(jpe?g|png)$', caseSensitive: false), '.webp')
      : image;

  factory CartItemModel.fromJson(Map<String, dynamic> json){
    return CartItemModel(
        productId: json['productId'],
        title: json['title'],
        price: (json['price'] as num).toDouble(),
        image: _currentImage(json['image']),
        quantity: json['quantity'],
        weight: (json['weight'] as num? ?? 0).round(),
        variationId: json['variationId'],
        brandName: json['brandName'],
        selectedVariation: json['selectedVariation'] != null ? Map<String, dynamic>.from(json['selectedVariation']) : null,
    );
  }
}