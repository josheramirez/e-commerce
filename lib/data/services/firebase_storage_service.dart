import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

class FirebaseStorageService extends GetxController {
  static FirebaseStorageService get instance => Get.find();

  final _firebaseStorage = FirebaseStorage.instance;

  // Upload Local Asseets from IDE
  // Returns a Uin8List containing image data
  Future<Uint8List> getImageDataFromAssets(String path) async {
    try {
      final byteData = await rootBundle.load(path);
      final imageData = byteData.buffer.asUint8List(byteData.offsetInBytes, byteData.lengthInBytes);
      return imageData;
    } catch (e) {
        throw 'No se pudo cargar la imagen.';
    }
  }

  // Upload Image using ImageData on Cloud Firebase Storage
  // Returns the downloas URL of the uploaded image.
  Future<String> uploadImageData(String path, Uint8List image, String name) async{
    try {
      final ref = _firebaseStorage.ref(path).child(name);
      await ref.putData(image);
      final url = await ref.getDownloadURL();
      return url;
    } catch (e) {
        // Handle exception gracefully
        if (e is FirebaseException) {
          throw 'No se pudo subir la imagen. Inténtalo de nuevo.';
        }else if(e is SocketException){
          throw 'No hay conexión a internet.';
        }else if(e is PlatformException){
          throw 'No se pudo subir la imagen. Inténtalo de nuevo.';
        }else {
          throw 'Algo salió mal. Inténtalo de nuevo.';
        }
    }
  }

  // Upload Image on Cloud Firebase Storage
  // Returns the download Url of the uploaded image
  Future<String> uploadImageFile(String path, XFile image) async{
    try {
      final ref = _firebaseStorage.ref(path).child(image.name);
      await ref.putFile(File(image.path));
      final url = await ref.getDownloadURL();
      return url;
    } catch (e) {
        // Handle exception gracefully
        if (e is FirebaseException) {
          throw 'No se pudo subir la imagen. Inténtalo de nuevo.';
        }else if(e is SocketException){
          throw 'No hay conexión a internet.';
        }else if(e is PlatformException){
          throw 'No se pudo subir la imagen. Inténtalo de nuevo.';
        }else {
          throw 'Algo salió mal. Inténtalo de nuevo.';
        }
    }
  }

}