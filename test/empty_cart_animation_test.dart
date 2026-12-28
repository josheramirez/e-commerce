import 'package:e_commerce/common/widgets/loaders/animation_loader.dart';
import 'package:e_commerce/utils/constants/images.dart';
import 'package:e_commerce/utils/theme/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';

void main() {
  for (final size in const [Size(360, 640), Size(800, 360), Size(1536, 730)]) {
    testWidgets('the cat with the empty cart and its button can be used in $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var pressed = false;
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          appBar: AppBar(),
          body: AnimationLoaderWidget(
            text: 'El carro está vacío',
            animation: Images.cartEmptyAnimation,
            showAction: true,
            actionText: 'Vamos a llenarlo',
            onActionPressed: () => pressed = true,
          ),
        ),
      ));
      // The library and the file are loaded outside of the fake clock of the test
      bool loaded() => tester.widgetList<RawLottie>(find.byType(RawLottie)).any((cat) => cat.composition != null);
      for (var i = 0; i < 40 && !loaded(); i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(loaded(), isTrue);
      await tester.ensureVisible(find.text('Vamos a llenarlo'));
      await tester.pump();
      await tester.tap(find.text('Vamos a llenarlo'));
      expect(pressed, isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
