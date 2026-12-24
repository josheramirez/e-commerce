import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:e_commerce/data/repositories/adress/address_repository.dart';
import 'package:e_commerce/features/personalization/models/address_model.dart';
import 'package:e_commerce/features/personalization/screens/address/add_new_address.dart';
import 'package:e_commerce/features/personalization/screens/address/widgets/single_address.dart';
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
  final country = TextEditingController();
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

  // Fetch All user Addresses
  Future<List<AddressModel>> getAllUserAddresses() async {
    try {
      final addresses = await addressRepository.fetchUserAddress();
      selectedAddress.value = addresses.firstWhere(
        (address) => address.selectedAddress,
        orElse: () => AddressModel.empty(),
      );
      return addresses;
    } catch (e) {
      Loaders.errorSnackBar(title: 'Direccion no encontrada!', message: e.toString());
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
      Loaders.errorSnackBar(title: 'Error en Seleccion', message: e.toString());
    }
  }

  // Add new Address
  Future addNewAddress() async {
    try {
      // Start Loading
      FullScreenLoader.openLoadingDialog(
        'Guardando Direccion',
        Images.loadingAnimation,
      );

      // Check Internet Connectivity
      final isConnected = await NetworkManager.instance.isConnected();
      if (!isConnected) {
        FullScreenLoader.stopLoading();
        return;
      }

      // Form Validation
      if (!addressFormKey.currentState!.validate()) {
        FullScreenLoader.stopLoading();
        return;
      }

      // Save Address Data
      final address = AddressModel(
        id: '',
        name: name.text.trim(),
        phoneNumber: phoneNumber.text.trim(),
        street: street.text.trim(),
        city: city.text.trim(),
        state: state.text.trim(),
        postalCode: postalCode.text.trim(),
        country: country.text.trim(),
        selectedAddress: true,
      );

      final id = await addressRepository.addAddress(address);

      // Update Selected Address status
      address.id = id;
      await selectAddress(address);

      // Remove Loader
      FullScreenLoader.stopLoading();

      // Show Success Message
      Loaders.successSnackBar(
        title: "Felicitaciones",
        message: 'Tu direccion ha sido guardad.',
      );

      // Refresh Addresses Data
      reloadAddresses();

      // Reset fields
      resetFormFields();

      // Redirect
      Navigator.of(Get.context!).pop();
    } catch (e) {
      FullScreenLoader.stopLoading();
      Loaders.errorSnackBar(
        title: 'Direccion no encontrada',
        message: e.toString(),
      );
    }
  }

  // Reset all values
  void resetFormFields() {
    name.clear();
    phoneNumber.clear();
    street.clear();
    city.clear();
    state.clear();
    postalCode.clear();
    country.clear();
    addressFormKey.currentState?.reset();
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
                title: 'Seleccionar Direccion',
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
                    return const Center(child: Text('No Hay Datos'));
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
                  onPressed: () => Get.to(() => AddNewAddressScreen()),
                  child: const Text('Agregar nueva direccion'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
