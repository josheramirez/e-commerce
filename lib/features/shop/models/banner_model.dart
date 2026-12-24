import 'package:cloud_firestore/cloud_firestore.dart';

class BannerModel {
  String imageUrl;
  final String targetScreen;
  final bool active;
  final int order;
  
  BannerModel({required this.imageUrl, required this.targetScreen, required this.active, this.order = 0});

  Map<String, dynamic> toJson(){
    return{
      'imageUrl' : imageUrl,
      'targetScreen' : targetScreen,
      'active' : active,
      'order' : order
    };
  }

  factory BannerModel.fromSnapshot(DocumentSnapshot snapshot){
    final data = snapshot.data() as Map<String, dynamic>;
    return BannerModel(
      imageUrl: data['imageUrl'] ?? '',
      targetScreen:  data['targetScreen'] ?? '',
      active: data['active']  ?? false,
      order: data['order'] ?? 0
    );
  }
}