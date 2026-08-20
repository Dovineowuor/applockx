import 'package:flutter_test/flutter_test.dart';
import 'package:applockx/core/constants/app_constants.dart';

void main() {
  test('AppConstants has expected channel names', () {
    expect(AppConstants.securityBridgeChannel, isNotEmpty);
    expect(AppConstants.accessibilityEventChannel, isNotEmpty);
  });
}
