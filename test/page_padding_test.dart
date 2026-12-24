import 'package:e_commerce/common/layout/grid_layout.dart';
import 'package:e_commerce/common/layout/page_padding.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> show(WidgetTester tester, double width, Widget body) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, 800);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: body)));
  }

  const content = SizedBox(key: Key('content'), width: double.infinity, height: 50);
  const page = PagePadding(padding: EdgeInsets.all(24), child: content);

  testWidgets('on phones the content uses the whole width', (tester) async {
    await show(tester, 390, page);
    expect(tester.getRect(find.byKey(const Key('content'))), const Rect.fromLTWH(24, 24, 342, 50));
  });

  testWidgets('on computers the content is limited and centered', (tester) async {
    await show(tester, 1440, page);
    final rect = tester.getRect(find.byKey(const Key('content')));
    expect(rect.width, USizes.contentWidth - 48);
    expect(rect.center.dx, 720);
  });

  for (final (width, columns) in [(390.0, 2), (1440.0, 5)]) {
    testWidgets('with $width of width there are $columns products per row', (tester) async {
      await show(
        tester,
        width,
        CustomScrollView(slivers: [
          SliverPagePadding(
            padding: const EdgeInsets.all(24),
            sliver: SliverGridLayout(itemCount: 10, itemBuilder: (_, i) => SizedBox(key: ValueKey(i))),
          ),
        ]),
      );
      final top = tester.getTopLeft(find.byKey(const ValueKey(0))).dy;
      final row = [for (var i = 0; i < columns + 1; i++) tester.getTopLeft(find.byKey(ValueKey(i))).dy == top];
      expect(row, [for (var i = 0; i < columns; i++) true, false]);
    });
  }
}
