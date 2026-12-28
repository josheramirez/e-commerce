import 'package:e_commerce/features/shop/controllers/product/favorites_controller.dart';
import 'package:e_commerce/features/shop/controllers/cart_controller.dart';
import 'package:e_commerce/features/personalization/controllers/address_controller.dart';
import 'package:e_commerce/features/personalization/controllers/user_controller.dart';
import 'package:e_commerce/data/repositories/order/order_repository.dart';
import 'package:e_commerce/data/repositories/user/user_repository.dart';
import 'package:e_commerce/features/authentication/screens/login/login.dart';
import 'package:e_commerce/features/authentication/screens/singup/verify_email.dart';
import 'package:e_commerce/navigation_menu.dart';
import 'package:e_commerce/utils/exceptions/firebase_auth_exceptions.dart';
import 'package:e_commerce/utils/exceptions/firebase_exceptions.dart';
import 'package:e_commerce/utils/exceptions/format_exceptions.dart';
import 'package:e_commerce/utils/exceptions/platform_exceptions.dart';
import 'package:e_commerce/utils/local_storage/storage_utility.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthenticationRepository extends GetxController {
  static AuthenticationRepository get instance => Get.find();

  // Variables
  final deviceStorage = GetStorage();
  final _auth = FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;

  // Called from main.dart an app launch
  @override
  void onReady() async {
    try {
      // Redirect to the appropiate screen
      await screenRedirect();
    } finally {
      // The native splash covers LoadingScreen until then, so nothing waits for its logo
      FlutterNativeSplash.remove();
    }

    // delete this for real login

    // Initialize User Specific Storage
    // await LocalStorage.init('2');

    // Get.off(() => NavigationMenu());
  }

  Future<void> screenRedirect() async {
    final user = _auth.currentUser;

    if (user != null && !user.isAnonymous && !user.emailVerified) {
      Get.offAll(() => VerifyEmailScreen(email: user.email));
      return;
    }

    // Visitors use the store too: the login is asked by openWithLogin()
    await LocalStorage.initFor(isGuest ? null : user?.uid);
    _loadSession();

    final next = isGuest ? null : _afterLogin;
    _afterLogin = null;

    // offAll, because off() does nothing if the address is already /NavigationMenu
    Get.offAll(() => NavigationMenu());
    if (next != null) Get.to(next);
  }

  /// Loads the cart, the favorites and the name of who is using the app now
  void _loadSession() {
    if (Get.isRegistered<CartController>()) {
      CartController.instance.loadCartItems();
    } else {
      Get.put(CartController(), permanent: true);
    }
    if (Get.isRegistered<FavoritesController>()) {
      FavoritesController.instance.initFavorites();
    } else {
      Get.put(FavoritesController(), permanent: true);
    }
    if (Get.isRegistered<UserController>()) {
      UserController.instance.fetchUserRecord(); // The store is shown meanwhile
    } else {
      Get.put(UserController(), permanent: true);
    }
  }

  /// Nobody has logged in. A visitor who is buying has an anonymous session.
  bool get isGuest => currentUser?.isAnonymous ?? true;

  /// There are orders to show: the ones of an account, or of a visitor who bought without one
  bool get hasSession => currentUser != null;

  static const guestsNotAllowed = 'No se pudo continuar sin cuenta. Inicia sesión para comprar.';

  /// Opens the checkout. Visitors don't need an account or, if Firebase doesn't let them in without one, log in first.
  Future<void> openCheckout(Widget Function() screen) async {
    try {
      await startGuestSession();
    } catch (e) {
      if (e == guestsNotAllowed) return openWithLogin(screen);
      // Without internet: it is tried again when the address is saved
    }
    Get.to(screen);
  }

  /// Lets a visitor save an address and buy without an account.
  /// Needs the anonymous access of Firebase: Authentication > Sign-in method
  Future<void> startGuestSession() async {
    if (hasSession) return;
    try {
      await _auth.signInAnonymously();
    } on FirebaseAuthException catch (e) {
      debugPrint('Guest session: ${e.code}');
      throw e.code == 'network-request-failed' ? 'No hay conexión a internet.' : guestsNotAllowed;
    }
  }

  /// Logs in and, if the visitor had bought without an account, moves those orders to it
  Future<UserCredential> _keepingGuestOrders(Future<UserCredential> Function() signIn) async {
    String? guestToken;
    try {
      if (hasSession && isGuest) guestToken = await currentUser!.getIdToken();
    } catch (e) {
      debugPrint('Guest token: $e');
    }
    final credential = await signIn();
    if (guestToken != null) {
      try {
        await Get.put(OrderRepository()).claimGuestOrders(guestToken);
        if (Get.isRegistered<AddressController>()) AddressController.instance.reloadAddresses();
      } catch (e) {
        debugPrint('Guest orders: $e'); // They have the email of the order, and the login goes on
      }
    }
    return credential;
  }

  /// What the visitor was going to open when the login was asked
  Widget Function()? _afterLogin;

  /// Opens a screen that needs an account. Visitors log in first, and then it is opened.
  void openWithLogin(Widget Function() screen) {
    if (!isGuest) {
      Get.to(screen);
      return;
    }
    _afterLogin = screen;
    Get.to(() => const LoginScreen())?.then((_) => _afterLogin = null); // Went back without logging in
  }

  // EmailAuthentication - LOGIN
  Future<UserCredential> loginWithEmailAndPassword(
    String email,
    String password,
  ) async {
    try {
      return await _keepingGuestOrders(() => _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      ));
    } on FirebaseAuthException catch (e) {
      throw UFirebaseAuthException(e.code).message;
    } on FirebaseException catch (e) {
      throw UFirebaseException(e.code).message;
    } on FormatException catch (_) {
      throw UFormatException();
    } on PlatformException catch (e) {
      throw UPlatformException(e.code).message;
    } catch (e) {
      throw 'Algo salió mal. Inténtalo de nuevo.';
    }
  }

  // EmailAuthentication - REGISTER
  Future<UserCredential> registerWithEmailAndPassword(
    String email,
    String password,
  ) async {
    try {
      return await _keepingGuestOrders(() => _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      ));
    } on FirebaseAuthException catch (e) {
      throw UFirebaseAuthException(e.code).message;
    } on FirebaseException catch (e) {
      throw UFirebaseException(e.code).message;
    } on FormatException catch (_) {
      throw UFormatException();
    } on PlatformException catch (e) {
      throw UPlatformException(e.code).message;
    } catch (e) {
      debugPrint(e.toString());
      throw 'Algo salió mal. Inténtalo de nuevo.';
    }
  }

  // EmailAuthentication - MAIL VERIFICATION
  Future<void> sendEmailVerification() async {
    try {
      await _auth.currentUser?.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw UFirebaseAuthException(e.code).message;
    } on FirebaseException catch (e) {
      throw UFirebaseException(e.code).message;
    } on FormatException catch (_) {
      throw UFormatException();
    } on PlatformException catch (e) {
      throw UPlatformException(e.code).message;
    } catch (e) {
      throw 'Algo salió mal. Inténtalo de nuevo.';
    }
  }

  // EmailAuthentication - FORGET PASSWORD
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw UFirebaseAuthException(e.code).message;
    } on FirebaseException catch (e) {
      throw UFirebaseException(e.code).message;
    } on FormatException catch (_) {
      throw UFormatException();
    } on PlatformException catch (e) {
      throw UPlatformException(e.code).message;
    } catch (e) {
      throw 'Algo salió mal. Inténtalo de nuevo.';
    }
  }

  // ReAuthenticate - RE AUTHENTICATE USER
  Future<void> reAuthenticateWithEmailAndPassword(
    String email,
    String password,
  ) async {
    try {
      // Create credentials
      AuthCredential credential = EmailAuthProvider.credential(
        email: email,
        password: password,
      );

      // ReAuthenticate
      await _auth.currentUser!.reauthenticateWithCredential(credential);
    } on FirebaseAuthException catch (e) {
      throw UFirebaseAuthException(e.code).message;
    } on FirebaseException catch (e) {
      throw UFirebaseException(e.code).message;
    } on FormatException catch (_) {
      throw UFormatException();
    } on PlatformException catch (e) {
      throw UPlatformException(e.code).message;
    } catch (e) {
      throw 'Algo salió mal. Inténtalo de nuevo.';
    }
  }

  // GoogleAuthentication - GOOGLE
  // In the web the address of the store must be in Firebase: Authentication > Settings > Authorized domains
  // Null if the user cancels. With `reauthenticate` it only accepts the account that is already open.
  Future<UserCredential?> signInWithGoogle({bool reauthenticate = false}) async {
    try {
      if (kIsWeb) {
        final provider = GoogleAuthProvider();
        return await (reauthenticate ? _auth.currentUser!.reauthenticateWithPopup(provider) : _keepingGuestOrders(() => _auth.signInWithPopup(provider)));
      }

      // Trigger the authentication flow
      final GoogleSignInAccount? userAccount = await GoogleSignIn().signIn();

      if (userAccount == null) return null;

      // Obtain the auth details from the request
      final GoogleSignInAuthentication googleAuth = await userAccount.authentication;

      // Create new Credential
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Once signed in, return the UserCredential
      return await (reauthenticate ? _auth.currentUser!.reauthenticateWithCredential(credential) : _keepingGuestOrders(() => _auth.signInWithCredential(credential)));
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-mismatch') throw 'Elige la misma cuenta de Google con la que iniciaste sesión.';
      if (const ['popup-closed-by-user', 'cancelled-popup-request'].contains(e.code)) return null;
      if (e.code == 'popup-blocked') throw 'El navegador bloqueó la ventana de Google. Permite las ventanas emergentes e inténtalo de nuevo.';
      if (e.code == 'unauthorized-domain') throw 'El inicio de sesión con Google no está disponible en esta dirección.';
      throw UFirebaseAuthException(e.code).message;
    } on FirebaseException catch (e) {
      throw UFirebaseException(e.code).message;
    } on FormatException catch (_) {
      throw UFormatException();
    } on PlatformException catch (e) {
      throw UPlatformException(e.code).message;
    } catch (e) {
      debugPrint('Something is went wrong: $e');
      return null;
    }
  }

  // LogoutUser - Valid for any authentication
  Future<void> logout() async {
    try {
      // await GoogleSignIn().signOut();
      await FirebaseAuth.instance.signOut();
      await screenRedirect(); // Back to the store, as a visitor
    } on FirebaseAuthException catch (e) {
      throw UFirebaseAuthException(e.code).message;
    } on FirebaseException catch (e) {
      throw UFirebaseException(e.code).message;
    } on FormatException catch (_) {
      throw UFormatException();
    } on PlatformException catch (e) {
      throw UPlatformException(e.code).message;
    } catch (e) {
      throw 'Algo salió mal. Inténtalo de nuevo.';
    }
  }

  // DELETE USER
  Future<void> deleteAccount() async {
    try {
      // await GoogleSignIn().signOut();
      await UserRepository.instance.removeUserRecord(_auth.currentUser!.uid);
      await _auth.currentUser?.delete();
    } on FirebaseAuthException catch (e) {
      throw UFirebaseAuthException(e.code).message;
    } on FirebaseException catch (e) {
      throw UFirebaseException(e.code).message;
    } on FormatException catch (_) {
      throw UFormatException();
    } on PlatformException catch (e) {
      throw UPlatformException(e.code).message;
    } catch (e) {
      throw 'Algo salió mal. Inténtalo de nuevo.';
    }
  }
}
