import 'dart:async';

import 'package:e_commerce/common/images/circular_image.dart';
import 'package:e_commerce/common/widgets/commmo_shapes/containers/rounded_image.dart';
import 'package:e_commerce/common/widgets/shimmer/image_shimmer.dart';
import 'package:e_commerce/common/widgets/shimmer/shimmer_effect.dart';
import 'package:e_commerce/utils/constants/images.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// An image that finishes when the test says so
class _SlowImage extends ImageProvider<_SlowImage> {
  final completer = Completer<ImageInfo>();

  @override
  Future<_SlowImage> obtainKey(ImageConfiguration configuration) async => this;

  @override
  ImageStreamCompleter loadImage(_SlowImage key, ImageDecoderCallback decode) =>
      OneFrameImageStreamCompleter(completer.future);
}

void main() {
  Widget page(Widget child) => MaterialApp(
    home: Scaffold(body: Center(child: child)),
  );

  Widget slow(_SlowImage image) => page(
    SizedBox(
      width: 100,
      height: 80,
      child: Image(image: image, frameBuilder: imageShimmer(), errorBuilder: imageError),
    ),
  );

  testWidgets('shimmers until the image is loaded', (tester) async {
    final image = _SlowImage();
    await tester.pumpWidget(slow(image));
    await tester.pump();
    expect(tester.getSize(find.byType(ShimmerEffect)), const Size(100, 80));

    final photo = await tester.runAsync(() => createTestImage(width: 10, height: 10));
    image.completer.complete(ImageInfo(image: photo!));
    await tester.pump();
    await tester.pump();
    expect(find.byType(ShimmerEffect), findsNothing);
    expect(find.byType(RawImage), findsOneWidget);
  });

  testWidgets('a photo that fails stops shimmering', (tester) async {
    final image = _SlowImage();
    await tester.pumpWidget(slow(image));
    image.completer.completeError('offline');
    await tester.pump();
    await tester.pump();
    expect(find.byType(ShimmerEffect), findsNothing);
    expect(find.byIcon(Icons.image_not_supported_outlined), findsOneWidget);
  });

  testWidgets('the images of the app shimmer', (tester) async {
    await tester.pumpWidget(
      page(
        const Column(
          children: [
            RoundedImage(width: 120, height: 90, imageUrl: Images.logoAppWhite),
            CircularImage(image: Images.logoAppWhite),
          ],
        ),
      ),
    );
    expect(find.byType(ShimmerEffect), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
