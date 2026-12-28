import 'package:e_commerce/utils/constants/enums.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_commerce/features/shop/models/brand_model.dart';
import 'package:e_commerce/features/shop/models/product_attribute_model.dart';
import 'package:e_commerce/features/shop/models/product_variation_model.dart';

class ProductModel {
  String id;
  int stock;
  String? sku;
  double price;
  String title;
  DateTime? date;
  double salePrice;
  String thumbnail;
  bool? isFeatured;
  BrandModel? brand;
  String? description;
  String? categoryId;
  List<String>? images;
  String productType;
  List<ProductAttributeModel>? productAttributes;
  List<ProductVariationModel>? productVariations;
  String? size;

  /// Grams, with its packaging. 0 to use the normal weight of the settings.
  int weight;

  ProductModel(
    {
      required this.id,
      required this.title,
      required this.stock,
      required this.price,
      required this.thumbnail,
      required this.productType,
      this.sku,
      this.brand,
      this.date,
      this.images,
      this.salePrice = 0.0,
      this.isFeatured,
      this.productVariations,
      this.description,
      this.productAttributes,
      this.categoryId,
      this.size,
      this.weight = 0,
    });

  /// Units of the product, or of all its variations
  int get totalStock => productType == ProductType.variable.toString()
      ? (productVariations ?? []).fold(0, (total, variation) => total + variation.stock)
      : stock;

  static String stockLabel(int stock) => stock < 1 ? 'Sin stock' : stock == 1 ? '1 unidad' : '$stock unidades';

  static ProductModel empty() => ProductModel(id: '', title: '', stock: 0, price: 0, thumbnail: '', productType: '');

  Map<String, dynamic> toJson() {
    return {
      'sku': sku,
      'title': title,
      'stock': stock,
      'price': price,
      'images': images ?? [],
      'thumbnail': thumbnail,
      'salePrice': salePrice,
      'isFeatured': isFeatured ?? false,
      'size': size,
      'weight': weight,
      'categoryId': categoryId,
      'brand': brand?.toJson(),
      'description': description,
      'productType': productType,
      'productAttributes': productAttributes != null ? productAttributes!.map((e) => e.toJson()).toList() : [],
      'productVariations': productVariations != null ? productVariations!.map((e) => e.toJson()).toList() : [],
      'date' : date
    };
  }

  factory ProductModel.fromSnapshot(DocumentSnapshot<Map<String, dynamic>> document) =>
      ProductModel.fromMap(document.id, document.data() ?? const {});

  factory ProductModel.fromMap(String id, Map<String, dynamic> data) {
    return ProductModel(
      id: id,
      title: data['title'] ?? '',
      stock: data['stock'] ?? 0,
      price: double.parse((data['price'] ?? 0.0).toString()),
      thumbnail: data['thumbnail'] ?? '',
      productType: data['productType'] ?? ProductType.single.toString(),
      sku: data['sku'] ?? '',
      salePrice: double.parse((data['salePrice'] ?? 0.0).toString()),
      isFeatured: data['isFeatured'] ?? false,
      brand: BrandModel.fromJson(data['brand']),
      description: data['description'] ?? '',
      categoryId: data['categoryId'] ?? '',
      size: data['size'],
      weight: (data['weight'] as num? ?? 0).round(),
      images: List<String>.from(data['images'] ?? const []),
      productAttributes: [
        for (final attribute in data['productAttributes'] ?? const []) ProductAttributeModel.fromJson(attribute),
      ],
      productVariations: [
        for (final variation in data['productVariations'] ?? const []) ProductVariationModel.fromJson(variation),
      ],
      date: (data['date'] as Timestamp?)?.toDate(),
    );
  }
}
