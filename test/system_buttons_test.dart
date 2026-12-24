import 'package:e_commerce/common/layout/system_buttons_area.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  const height = 800.0;

  Future<void> open(WidgetTester tester, {double buttons = 0, double keyboard = 0}) async {
    tester.view
      ..physicalSize = const Size(400, height)
      ..devicePixelRatio = 1
      ..viewPadding = FakeViewPadding(top: 30, bottom: buttons)
      ..padding = FakeViewPadding(top: 30, bottom: keyboard > 0 ? 0 : buttons)
      ..viewInsets = FakeViewPadding(bottom: keyboard);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(GetMaterialApp(
      builder: (_, child) => SystemButtonsArea(child: child!),
      home: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(title: const Text('Title')),
          body: Align(
            alignment: Alignment.bottomCenter,
            child: TextButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                builder: (_) => const SizedBox(height: 100, width: 400, child: Text('sheet')),
              ),
              child: const Text('open'),
            ),
          ),
          bottomNavigationBar: const SizedBox(key: Key('bar'), height: 60),
        ),
      ),
    ));
  }

  // Three buttons, gestures, and a browser or an old phone
  for (final buttons in [48.0, 24.0, 0.0]) {
    testWidgets('with $buttons of system buttons nothing is behind them', (tester) async {
      await open(tester, buttons: buttons);
      expect(tester.getBottomLeft(find.byKey(const Key('bar'))).dy, height - buttons);
      expect(tester.getTopLeft(find.byType(AppBar)).dy, 0); // The header still fills the top
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(tester.getBottomLeft(find.byType(BottomSheet)).dy, height - buttons);
    });
  }

  testWidgets('the space is not added twice over the keyboard', (tester) async {
    await open(tester, buttons: 48, keyboard: 300);
    expect(tester.getBottomLeft(find.byType(TextButton)).dy, height - 300);
  });
}
