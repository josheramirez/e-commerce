import 'package:e_commerce/common/widgets/loaders/animation_loader.dart';
import 'package:e_commerce/utils/constants/images.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';

void main() {
  testWidgets('the cat of a new order celebrates only once', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Center(child: SizedBox.square(
        dimension: 200,
        child: AppAnimation(asset: Images.orderCompleteAnimation, side: 200, repeat: false),
      )),
    ));
    // The library and the file are loaded outside of the fake clock of the test
    bool loaded() => tester.widgetList<RawLottie>(find.byType(RawLottie)).any((cat) => cat.composition != null);
    for (var i = 0; i < 40 && !loaded(); i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(loaded(), isTrue);
    expect(tester.getSize(find.byType(RawLottie)), const Size.square(200));
    await tester.pumpAndSettle(); // Never ends if it repeats
    expect(tester.widget<RawLottie>(find.byType(RawLottie)).progress, 1);
    expect(tester.takeException(), isNull);
  });
}
