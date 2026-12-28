import 'package:e_commerce/data/repositories/authentication/authentication_repository.dart';
import 'package:e_commerce/routes/routes.dart';
import 'package:e_commerce/routes/startup_middleware.dart';
import 'package:flutter/widgets.dart';

/// For the orders: also visitors who bought without an account can see theirs
class SessionMiddleware extends StartupMiddleware {
  @override
  RouteSettings? redirect(String? route) =>
      super.redirect(route) ??
      (AuthenticationRepository.instance.hasSession ? null : const RouteSettings(name: Routes.signIn));
}

/// For the screens with data of the customer: visitors see the login instead.
class LoginMiddleware extends StartupMiddleware {
  @override
  RouteSettings? redirect(String? route) =>
      super.redirect(route) ??
      (AuthenticationRepository.instance.isGuest ? const RouteSettings(name: Routes.signIn) : null);
}
