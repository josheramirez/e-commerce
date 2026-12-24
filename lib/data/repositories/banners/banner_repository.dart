import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_commerce/data/repositories/firebase_call.dart';
import 'package:e_commerce/features/shop/models/banner_model.dart';
import 'package:get/get.dart';

class BannerRepository extends GetxController{
  static BannerRepository get instance => Get.find();

  final _db = FirebaseFirestore.instance;

  Future<List<BannerModel>> getAllBanners() => firebaseCall(() async {
    final result = await _db.collection('Banners').where('active', isEqualTo: true).get();
    return result.docs.map(BannerModel.fromSnapshot).toList()..sort((a, b) => a.order.compareTo(b.order));
  });

  /// Texts of the news bar on Inicio
  Future<List<String>> getNews() => firebaseCall(() async {
    final result = await _db.collection('News').where('active', isEqualTo: true).get();
    final news = result.docs.map((document) => document.data()).toList()
      ..sort((a, b) => (a['order'] as num? ?? 0).compareTo(b['order'] as num? ?? 0));
    return [
      for (final item in news)
        if ((item['text'] ?? '') != '') item['text'] as String,
    ];
  });
}
