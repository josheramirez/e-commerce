import 'package:e_commerce/routes/routes.dart';
import 'package:e_commerce/utils/local_storage/storage_utility.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

/// Refreshing a web page opens its address before the user storage is ready.
/// Shows the loading screen instead, until AuthenticationRepository redirects.
class StartupMiddleware extends GetMiddleware {
  @override
  RouteSettings? redirect(String? route) =>
      LocalStorage.isReady ? null : const RouteSettings(name: Routes.home);
}
