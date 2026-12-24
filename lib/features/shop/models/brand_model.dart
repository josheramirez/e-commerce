
import 'package:cloud_firestore/cloud_firestore.dart';

class BrandModel{
  String id;
  String name;
  String image;
  bool? isFeatured;
  int? productsCount;


  BrandModel({
    required this.id,
    required this.image,
    required this.name,
    this.isFeatured,
    this.productsCount
  });

  /// Empty Helper Function
  static BrandModel empty() => BrandModel(id: '', image: '', name: '');

  /// Convert Model to Json/Map
  Map<String, dynamic> toJson(){
    return {
      'id': id,
      'name': name,
      'image': image,
      'isFeatured': isFeatured ?? false,
      'productsCount' : productsCount ?? 0
    };
  }

  factory BrandModel.fromJson(Map<String, dynamic>? data){
    if(data == null || data.isEmpty) return BrandModel.empty();
    return BrandModel(
        id: data['id'] ?? '',
        image: data['image'] ?? '',
        name: data['name'] ?? '',
        isFeatured: data['isFeatured'] ?? false,
        productsCount: data['productsCount'] ?? 0
    );
  }

  factory BrandModel.fromSnapshot(DocumentSnapshot<Map<String, dynamic>> document) =>
      BrandModel.fromJson({...?document.data(), 'id': document.id});
}
