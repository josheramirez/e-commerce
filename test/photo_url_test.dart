import 'package:e_commerce/common/images/sized_image.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const storage = 'https://firebasestorage.googleapis.com/v0/b/flutter-backend-808a3.firebasestorage.app/o';

  test('the photos of the store are asked to Hosting', () {
    expect(photoUrl('$storage/Products%2FImages%2Fa%20b.webp?alt=media&token=1'),
        'https://lacopiachina.web.app/photos/Products/Images/a%20b.webp');
  });

  test('the other addresses do not change', () {
    for (final url in ['$storage/User%2FImages%2FProfile%2Fa.png?alt=media', 'https://example.com/a.png']) {
      expect(photoUrl(url), url);
    }
  });
}
