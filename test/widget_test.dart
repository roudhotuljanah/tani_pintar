import 'package:flutter_test/flutter_test.dart';
import 'package:tani_pintar/app/theme/app_theme.dart';

void main() {
  test('Theme Tani Pintar dapat dimuat', () {
    expect(AppTheme.lightTheme, isNotNull);
  });
}