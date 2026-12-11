import 'package:flutter_test/flutter_test.dart';
import 'package:photo_sweep/utils/date_format.dart';

void main() {
  test('formats a photo date', () {
    final String formatted = formatShortDate(DateTime(2024, 3, 7));
    expect(formatted, 'Mar 7, 2024');
  });

  test('includes time of day', () {
    final String formatted = formatPhotoDate(DateTime(2024, 3, 7, 14, 5));
    expect(formatted.contains('2:05 PM'), isTrue);
  });
}
