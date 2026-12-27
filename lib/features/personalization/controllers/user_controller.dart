import 'dart:io';

import 'package:e_commerce/data/repositories/authentication/authentication_repository.dart';
import 'package:e_commerce/data/repositories/user/user_repository.dart';
import 'package:e_commerce/features/authentication/models/user_model.dart';
import 'package:e_commerce/features/personalization/screens/profile/re_authentificate_user_login_form.dart';
import 'package:e_commerce/utils/constants/images.dart';
import 'package:e_commerce/utils/constants/loaders.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:e_commerce/utils/helpers/network_manager.dart';
import 'package:e_commerce/utils/popups/full_screen_loader.dart';
import 'package:file_picker/file_picker.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';


class UserController extends GetxController{
  static UserController get instance => Get.find();

  final profileLoading = false.obs;
  final userRepository = Get.put(UserRepository());
  Rx<UserModel> user = UserModel.empty().obs;

  final hidePassword = false.obs;
  final imageUploading = false.obs;
  final verifyEmail = TextEditingController();
  final verifyPassword = TextEditingController();
  GlobalKey<FormState> reAuthFormKey = GlobalKey<FormState>();



  @override
  void onInit(){
    fetchUserRecord();
    super.onInit();
  }

  Future<void> fetchUserRecord() async{
    try {
      profileLoading.value = true;
      final user = await userRepository.fetchUserDetails();
      this.user(user);
    } catch (e) {
      user(UserModel.empty());
    } finally{
      profileLoading.value = false;
    }
  }

  // Save user record from any registration provider
  Future<void> saveUserRecord(UserCredential? userCredentials) async{
    try {
// print('saveUserRecord(UserCredential? userCredentials)');
// print(userCredentials);
      // Refresh user record
      await fetchUserRecord();
      

      if(user.value.id.isEmpty){
        if (userCredentials != null) {
          // Convert Name to First and Last Name

          final nameParts = UserModel.nameParts(userCredentials.user!.displayName ?? '');
          // final username = UserModel.generateUsername(userCredentials.user!.displayName ?? '');


// print('username : ${username.toString()}');

          // Map Data
          final user = UserModel(
            id: userCredentials.user!.uid,
            firstName: userCredentials.additionalUserInfo!.profile?['given_name'] ?? nameParts[0], //nameParts[0], 
            lastName: userCredentials.additionalUserInfo!.profile?['family_name'] ?? nameParts.last,//nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '', 
            username: userCredentials.user!.displayName.toString(), 
            email: userCredentials.user?.email ?? '', 
            phoneNumber: userCredentials.user!.phoneNumber ?? '', 
            profilePicture: userCredentials.user!.photoURL ?? ''
          );


          // Save user Data
          await UserRepository.instance.saveUserRecord(user);
        }
      }
    } catch (e) {
      Loaders.warningSnackBar(
        title: 'Datos no guardados', 
        message: 'No se pudieron guardar tus datos. Puedes guardarlos de nuevo en tu perfil.'
      );
    }
  }

  // Delete Account Warning
  void deleteAccountWarningPopup(){
    Get.defaultDialog(
      contentPadding: EdgeInsets.all(USizes.md),
      title: 'Eliminar Cuenta',
      middleText: '¿Quieres eliminar tu cuenta? Se borrarán tus datos y no se puede deshacer.',
      confirm: ElevatedButton(
        onPressed: () async => deleteUserAccount(),
        style: ElevatedButton.styleFrom(backgroundColor: Colors.red, side: BorderSide(color: Colors.red)),
        child: Padding(padding: EdgeInsets.symmetric(horizontal:  USizes.lg), child: Text('Eliminar'))
      ),
      cancel: OutlinedButton(
        onPressed: () => Navigator.of(Get.overlayContext!).pop(), 
        child: Text('Cancelar')
      )
    );
  }

  // Delete User Account
  void deleteUserAccount() async {
    try {
      FullScreenLoader.openLoadingDialog('Procesando', Images.loadingAnimation);

      // First re-authenticate user
      final auth = AuthenticationRepository.instance;
      final provider = auth.currentUser!.providerData.map((e) => e.providerId).first;
      if (provider.isNotEmpty) {
        // re verify Auth Email
        if (provider == 'google.com') {
          // Without confirming it is their account, nothing is deleted
          if (await auth.signInWithGoogle(reauthenticate: true) == null) {
            FullScreenLoader.stopLoading();
            return;
          }
          await auth.deleteAccount();
          FullScreenLoader.stopLoading();
          auth.screenRedirect();
        }else if(provider == 'password'){
          FullScreenLoader.stopLoading();
          Get.to(() => ReAuthentificateLoginForm());
        }
      }
    } catch (e) {
      FullScreenLoader.stopLoading();
      Loaders.warningSnackBar(title: 'Ocurrió un problema', message: e.toString());
    }
  }

  // RE-AUTHENTICATE before deleting
  Future<void> reAuthenticateEmailAndPasswordUser() async{
    try {
      FullScreenLoader.openLoadingDialog('Procesando', Images.loadingAnimation);

      // Check Internet Connectivity
      final isConnected = await NetworkManager.instance.isConnected();
      if (!isConnected){
        //Remove Loader
        FullScreenLoader.stopLoading(); 
        return;
      }
      
      // Form Validation
      if(!reAuthFormKey.currentState!.validate()){
        //Remove Loader
        FullScreenLoader.stopLoading(); 
        return;
      }

      await AuthenticationRepository.instance.reAuthenticateWithEmailAndPassword(verifyEmail.text.trim(), verifyPassword.text.trim());
      await AuthenticationRepository.instance.deleteAccount();
      FullScreenLoader.stopLoading();
      AuthenticationRepository.instance.screenRedirect();
      
    } catch (e) {
        FullScreenLoader.stopLoading();
        Loaders.warningSnackBar(title: 'Ocurrió un problema', message: e.toString());
    }
  }

  // Fetch User Details
  Future<void> fetchUserDetails() async{
    try {
      UserModel user = await userRepository.fetchUserDetails();
    } catch (e) {
      
    }
  }

  // Uplad Profile Image
  uploadUserProfilePicture() async{
    
    try {
      if (kIsWeb) {
        // Open the picker with the type parameter restricted to image
        FilePickerResult? result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['jpg', 'png'],
          allowMultiple: false, // Set to true if you want to allow multi-selection
          withData: true, 
        );

      if (result != null) {
        PlatformFile file = result.files.first;

        if (kIsWeb) {
          // Use bytes directly on the web
          Uint8List? fileBytes = file.bytes;
          String fileName = result.files.first.name;
          
          if (fileBytes != null) {
            final imageUrl = await userRepository.uploadToFirebaseWeb(fileBytes, fileName);

          // Update User Image Record
          Map<String, dynamic> json = {'profilePicture': imageUrl};
          await userRepository.updateSingleField(json);

          user.value.profilePicture = imageUrl;
          user.refresh();
          
          Loaders.successSnackBar(title: 'Felicitaciones', message: 'Tu Foto de Perfil a sido actualizada');
          }
          
        }

      }

      // if (result != null && result.files.single.path != null) {
      //   imageUploading.value = true;
        
      //   PlatformFile pickedFile = result.files.first;
      //   XFile xFile = pickedFile.xFile;
        
      //   // Now you can use it seamlessly across Mobile, Desktop, and Web!
      //   print("Picked file name: ${xFile.name}");
      //   print("File path: ${xFile.path}");
      //   // Do something with the image file (e.g., save to state, upload to server)
        
      //   // Upload Image
      //   final imageUrl = await userRepository.uploadImage('User/Images/Profile/', xFile);

      //   // Update User Image Record
      //   Map<String, dynamic> json = {'ProfilePicture': imageUrl};
      //   await userRepository.updateSingleField(json);

      //   user.value.profilePicture = imageUrl;
      //   user.refresh();
        
      //   Loaders.successSnackBar(title: 'Listo', message: 'Tu foto de perfil fue actualizada.');
      // } else {
      //   // User canceled the picker
      //   print("User canceled the picker");
      // }

      }else {
        final image = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 70, maxHeight: 512, maxWidth: 512);
        
        if (image != null) {
          imageUploading.value = true;
          // Upload Image
          final imageUrl = await userRepository.uploadImage('User/Images/Profile/', image);

          // Update User Image Record
          Map<String, dynamic> json = {'profilePicture': imageUrl};
          await userRepository.updateSingleField(json);

          user.value.profilePicture = imageUrl;
          user.refresh();

          
          Loaders.successSnackBar(title: 'Listo', message: 'Tu foto de perfil fue actualizada.');
        }
      }
    } catch (e) {
      Loaders.errorSnackBar(title: 'Ocurrió un problema', message: 'No se pudo cambiar la foto. Inténtalo de nuevo.');
    } finally {
      imageUploading.value = false;
    }
  }
}