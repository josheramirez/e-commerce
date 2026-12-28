import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:e_commerce/data/repositories/adress/address_repository.dart';
import 'package:e_commerce/features/personalization/models/address_model.dart';
import 'package:e_commerce/features/personalization/screens/address/add_new_address.dart';
import 'package:e_commerce/features/personalization/screens/address/widgets/single_address.dart';
import 'package:e_commerce/features/shop/controllers/shipping_controller.dart';
import 'package:e_commerce/features/shop/screens/home/home.dart';
import 'package:e_commerce/utils/constants/images.dart';
import 'package:e_commerce/utils/constants/loaders.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:e_commerce/utils/helpers/network_manager.dart';
import 'package:e_commerce/utils/popups/full_screen_loader.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class AddressController extends GetxController {
  static AddressController get instance => Get.find();

  final name = TextEditingController();
  final phoneNumber = TextEditingController();
  final street = TextEditingController();
  final postalCode = TextEditingController();
  final city = TextEditingController();
  final state = TextEditingController();
  GlobalKey<FormState> addressFormKey = GlobalKey<FormState>();

  RxBool refreshData = true.obs;
  final addressRepository = Get.put(AddressRepository());
  final Rx<AddressModel> selectedAddress = AddressModel.empty().obs;

  late Future<List<AddressModel>> myFuture;

  StreamSubscription<User?>? _session;

  @override
  void onInit() {
    super.onInit();
    myFuture = Future.value([]);
    // Each user has their own addresses: they are loaded on login and removed on logout
    _session = FirebaseAuth.instance.authStateChanges().listen((user) {
      selectedAddress.value = AddressModel.empty();
      reloadAddresses(signedIn: user != null);
    });
  }

  @override
  void onClose() {
    _session?.cancel();
    super.onClose();
  }

  void reloadAddresses({bool signedIn = true}) {
    myFuture = signedIn ? getAllUserAddresses() : Future.value([]);
    refreshData.toggle();
  }

  int _lastRequest = 0;

  // Fetch All user Addresses
  Future<List<AddressModel>> getAllUserAddresses() async {
    final request = ++_lastRequest;
    try {
      final addresses = await addressRepository.fetchUserAddress();
      if (request != _lastRequest) return addresses; // An older answer doesn't replace a newer one
      selectedAddress.value = addresses.firstWhere(
        (address) => address.selectedAddress,
        orElse: () => AddressModel.empty(),
      );
      return addresses;
    } catch (e) {
      Loaders.errorSnackBar(title: 'Error en las direcciones', message: e.toString());
      return [];
    }
  }

  Future<void> selectAddress(AddressModel newSelectedAddress) async {
    final previous = selectedAddress.value;
    selectedAddress.value = newSelectedAddress; // Shown at once, and saved after
    try {
      await addressRepository.selectAddress(newSelectedAddress.id);
    } catch (e) {
      selectedAddress.value = previous;
      Loaders.errorSnackBar(title: 'Error al seleccionar', message: e.toString());
    }
  }

  /// The address being edited, or null when the form is for a new one
  AddressModel? editing;

  /// Opens the form, empty or with the data of [address]
  void openForm([AddressModel? address]) {
    editing = address;
    addressFormKey = GlobalKey<FormState>(); // The previous form may still be closing
    resetFormFields();
    if (address != null) {
      name.text = address.name;
      phoneNumber.text = address.phoneNumber;
      street.text = address.street;
      city.text = address.city;
      state.text = address.state;
      postalCode.text = address.postalCode;
    } else if (Get.isRegistered<ShippingController>()) {
      // The commune where the shipping was calculated
      final place = ShippingController.instance.place.value;
      state.text = place.state;
      city.text = place.city;
    }
    Get.to(() => const AddNewAddressScreen());
  }

  void confirmDelete(AddressModel address) {
    Get.defaultDialog(
      title: 'Eliminar dirección',
      middleText: '¿Quieres eliminar "${address.name}"?',
      textConfirm: 'Eliminar',
      textCancel: 'Cancelar',
      onConfirm: () {
        Get.back();
        deleteAddress(address);
      },
    );
  }

  Future<void> deleteAddress(AddressModel address) async {
    try {
      final others = (await myFuture).where((other) => other.id != address.id);
      final wasSelected = selectedAddress.value.id == address.id;
      await addressRepository.deleteAddress(address.id, selectId: wasSelected ? others.firstOrNull?.id : null);
      reloadAddresses();
      Loaders.successSnackBar(title: 'Dirección eliminada');
    } catch (e) {
      Loaders.errorSnackBar(title: 'Error al eliminar', message: e.toString());
    }
  }

  // Save the form, as a new address or the changes of the edited one
  Future<void> saveAddress() async {
    // The errors are shown under each field
    if (!addressFormKey.currentState!.validate()) return;
    Get.focusScope?.unfocus();

    FullScreenLoader.openLoadingDialog('Guardando Dirección', Images.loadingAnimation);
    try {
      if (!await NetworkManager.instance.isConnected()) throw 'No hay conexión a internet.';

      final edited = editing;
      final address = AddressModel(
        id: edited?.id ?? '',
        name: name.text.trim(),
        phoneNumber: phoneNumber.text.trim(),
        street: street.text.trim(),
        city: city.text.trim(),
        state: state.text.trim(),
        postalCode: postalCode.text.trim(),
        country: 'Chile',
        selectedAddress: edited?.selectedAddress ?? true,
      );
      if (edited == null) {
        await addressRepository.addAddress(address);
      } else {
        await addressRepository.updateAddress(address);
      }
    } catch (e) {
      // The form stays open with what the user wrote
      FullScreenLoader.stopLoading();
      Loaders.errorSnackBar(title: 'Error al guardar', message: e.toString());
      return;
    }

    FullScreenLoader.stopLoading();
    Get.key.currentState!.pop(); // Back to the previous screen
    resetFormFields();
    reloadAddresses(); // Also selects the new address
    Loaders.successSnackBar(title: 'Dirección guardada');
  }

  // Reset all values
  void resetFormFields() {
    name.clear();
    phoneNumber.clear();
    street.clear();
    city.clear();
    state.clear();
    postalCode.clear();
  }

  // Show Addresses ModalBottomSheet at Checkout
  Future<dynamic> selectNewAddressPopup(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      builder: (_) => SingleChildScrollView(
        child: Container(
          padding: const EdgeInsets.all(USizes.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeading(
                title: 'Seleccionar Dirección',
                showActionButton: false,
              ),
              SizedBox(height: USizes.spaceBtwItems),
              FutureBuilder(
                future: getAllUserAddresses(),
                builder: (_, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (!snapshot.hasData ||
                      snapshot.data == null ||
                      snapshot.data!.isEmpty) {
                    return const Center(child: Text('No tienes direcciones guardadas'));
                  }
                  if (snapshot.hasError) {
                    return const Center(child: Text('Hubo un error.'));
                  }

                  final addresses = snapshot.data!;

                  return ListView.separated(
                    physics: NeverScrollableScrollPhysics(),
                    separatorBuilder: (context, index) =>
                        SizedBox(height: USizes.spaceBtwItems),
                    shrinkWrap: true,
                    itemCount: addresses.length,
                    itemBuilder: (_, index) => SingleAddress(
                      address: addresses[index],
                      onTap: () async {
                        selectAddress(addresses[index]);
                        Get.back();
                      },
                    ),
                  );
                },
              ),
              const SizedBox(height: USizes.defaultSpace * 2),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Get.back(); // Closes this list: the new address is selected when it is saved
                    openForm();
                  },
                  child: const Text('Agregar nueva dirección'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
