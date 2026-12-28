import 'package:e_commerce/utils/popups/full_screen_loader.dart';
import 'package:e_commerce/utils/theme/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lottie/lottie.dart';

void main() {
  for (final size in const [Size(360, 640), Size(800, 360), Size(1536, 730)]) {
    testWidgets('the cat of the loading message fits in $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(GetMaterialApp(theme: AppTheme.lightTheme, home: const Scaffold()));
      FullScreenLoader.openLoadingDialog('Procesando tu pedido');
      // The library and the file are loaded outside of the fake clock of the test
      for (var i = 0; i < 20 && find.byType(RawLottie).evaluate().isEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 50));
      }
      final cat = tester.getRect(find.byType(RawLottie));
      final text = tester.getRect(find.text('Procesando tu pedido'));
      expect(cat.width, greaterThan(150));
      expect(cat.top, greaterThanOrEqualTo(0));
      expect(text.bottom, lessThanOrEqualTo(size.height));
      expect(tester.takeException(), isNull);

      FullScreenLoader.stopLoading();
      await tester.pump(); // The closing starts
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.byType(RawLottie), findsNothing);
    });
  }
}
