import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_commerce/data/repositories/authentication/authentication_repository.dart';
import 'package:e_commerce/features/personalization/models/address_model.dart';
import 'package:get/get_instance/get_instance.dart';
import 'package:get/state_manager.dart';

class AddressRepository extends GetxController {
  static AddressRepository get instance => Get.find();

  final _db = FirebaseFirestore.instance;

  Future<List<AddressModel>> fetchUserAddress() async{
    try {
      final userId = AuthenticationRepository.instance.currentUser?.uid;
      if (userId == null) return []; // Visitor

      final result = await _db.collection('Users').doc(userId).collection('Addresses').get();
      return result.docs.map((documentSnapshot) => AddressModel.fromDocumentSnapshot(documentSnapshot)).toList();

    } catch (e) {
      throw 'No se pudieron cargar tus direcciones.';
    }
  }

  /// Marks [addressId] as the selected address and the others as not selected
  Future<void> selectAddress(String addressId) async{
    try {
      final addresses = _userAddresses();
      final batch = _db.batch();
      await _unselectOthers(batch, addresses, addressId);
      batch.update(addresses.doc(addressId), {'SelectedAddress': true});
      await batch.commit().timeout(_maxWait);
    } catch (e) {
      debugPrint('Select address: $e');
      throw 'No se pudo cambiar la dirección. Inténtalo de nuevo.';
    }
  }

  /// Saves a new address as the selected one, and returns its id. Everything is saved
  /// together, so there are never two selected addresses.
  Future<String> addAddress(AddressModel address) async{
    await AuthenticationRepository.instance.startGuestSession(); // Visitors can buy too
    try {
      final addresses = _userAddresses();
      final document = addresses.doc();
      final batch = _db.batch();
      await _unselectOthers(batch, addresses, document.id);
      batch.set(document, {...address.toJson(), 'Id': document.id, 'SelectedAddress': true});
      await batch.commit().timeout(_maxWait);
      return document.id;
    } catch (e) {
      debugPrint('Add address: $e');
      throw 'No se pudo guardar la dirección. Inténtalo de nuevo.';
    }
  }

  /// Saves the changes of an address, without changing which one is selected
  Future<void> updateAddress(AddressModel address) async {
    try {
      final data = address.toJson()..remove('SelectedAddress')..remove('DateTime');
      await _userAddresses().doc(address.id).update(data).timeout(_maxWait);
    } catch (e) {
      debugPrint('Update address: $e');
      throw 'No se pudo guardar la dirección. Inténtalo de nuevo.';
    }
  }

  /// Deletes an address. [selectId] is the one selected in its place, if it was the selected one.
  Future<void> deleteAddress(String addressId, {String? selectId}) async {
    try {
      final addresses = _userAddresses();
      final batch = _db.batch()..delete(addresses.doc(addressId));
      if (selectId != null) batch.update(addresses.doc(selectId), {'SelectedAddress': true});
      await batch.commit().timeout(_maxWait);
    } catch (e) {
      debugPrint('Delete address: $e');
      throw 'No se pudo eliminar la dirección. Inténtalo de nuevo.';
    }
  }

  // Without internet, Firestore waits forever instead of failing
  static const _maxWait = Duration(seconds: 15);

  CollectionReference<Map<String, dynamic>> _userAddresses() => _db
      .collection('Users')
      .doc(AuthenticationRepository.instance.currentUser!.uid)
      .collection('Addresses');

  Future<void> _unselectOthers(
    WriteBatch batch,
    CollectionReference<Map<String, dynamic>> addresses,
    String selectedId,
  ) async {
    final selected = await addresses.where('SelectedAddress', isEqualTo: true).get().timeout(_maxWait);
    for (final document in selected.docs) {
      if (document.id != selectedId) batch.update(document.reference, {'SelectedAddress': false});
    }
  }
}
