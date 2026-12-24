import 'package:e_commerce/features/shop/screens/home/widgets/news_ticker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the news stop out of view and start again when they are back', (tester) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: SingleChildScrollView(
          controller: scroll,
          child: const Column(
            children: [NewsTicker(news: ['Una noticia', 'Otra noticia']), SizedBox(height: 3000)],
          ),
        ),
      ),
    );
    final news = tester.widget<ListView>(find.byType(ListView)).controller!;

    Future<double> movement() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final start = news.offset;
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      return news.offset - start;
    }

    expect(await movement(), greaterThan(0));

    scroll.jumpTo(1000);
    expect(await movement(), 0);

    scroll.jumpTo(0);
    expect(await movement(), greaterThan(0));
  });
}
