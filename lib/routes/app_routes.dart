import 'package:e_commerce/routes/login_middleware.dart';
import 'package:e_commerce/features/authentication/screens/login/login.dart';
import 'package:e_commerce/features/authentication/screens/onboarding/onboarding.dart';
import 'package:e_commerce/features/authentication/screens/password_configuration/forget_password.dart';
import 'package:e_commerce/features/authentication/screens/singup/signup.dart';
import 'package:e_commerce/features/authentication/screens/singup/verify_email.dart';
import 'package:e_commerce/features/personalization/screens/address/address.dart';
import 'package:e_commerce/features/personalization/screens/profile/profile.dart';
import 'package:e_commerce/features/shop/screens/cart/cart.dart';
import 'package:e_commerce/features/shop/screens/checkout/checkout.dart';
import 'package:e_commerce/common/widgets/loaders/loading_screen.dart';
import 'package:e_commerce/features/shop/screens/order/order.dart';
import 'package:e_commerce/features/shop/screens/store/store.dart';
import 'package:e_commerce/features/shop/screens/wishlist/wishlist.dart';
import 'package:e_commerce/routes/routes.dart';
import 'package:e_commerce/routes/startup_middleware.dart';
import 'package:get/get.dart';

class AppRoutes {
  static final pages = [
    // GetX also uses '/' for addresses it doesn't know, like /NavigationMenu
    GetPage(name: Routes.home, page: () => const LoadingScreen()),
    GetPage(name: Routes.store, page: () => const StoreScreen(), middlewares: [StartupMiddleware()]),
    GetPage(name: Routes.wishlist, page: () => const WishlistScreen(), middlewares: [StartupMiddleware()]),
    GetPage(name: Routes.profile, page: () => const ProfileScreen(), middlewares: [LoginMiddleware()]),
    GetPage(name: Routes.order, page: () => const OrderScreen(), middlewares: [SessionMiddleware()]),
    GetPage(name: Routes.checkout, page: () => const CheckoutScreen(), middlewares: [SessionMiddleware()]),
    GetPage(name: Routes.cart, page: () => const CartScreen(), middlewares: [StartupMiddleware()]),
    GetPage(name: Routes.editProfile, page: () => const ProfileScreen(), middlewares: [LoginMiddleware()]),
    GetPage(name: Routes.userAddress, page: () => const UserAddressScreen(), middlewares: [LoginMiddleware()]),
    GetPage(name: Routes.signup, page: () => const SignupScreen(), middlewares: [StartupMiddleware()]),
    GetPage(name: Routes.verifyEmail, page: () => const VerifyEmailScreen(), middlewares: [StartupMiddleware()]),
    GetPage(name: Routes.signIn, page: () => const LoginScreen(), middlewares: [StartupMiddleware()]),
    GetPage(name: Routes.forgetPassword, page: () => const ForgetPasswordScreen(), middlewares: [StartupMiddleware()]),
    GetPage(name: Routes.onBoarding, page: () => const OnboardingScreen(), middlewares: [StartupMiddleware()]),
  ];
}