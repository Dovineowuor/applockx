import '../constants/app_constants.dart';

class Validators {
  Validators._();

  static String? pin(String? value) {
    if (value == null || value.isEmpty) return 'PIN is required';
    if (value.length < AppConstants.pinMinLength) {
      return 'PIN must be at least ${AppConstants.pinMinLength} digits';
    }
    if (value.length > AppConstants.pinMaxLength) {
      return 'PIN must be at most ${AppConstants.pinMaxLength} digits';
    }
    if (!RegExp(r'^\d+$').hasMatch(value)) return 'PIN must be numeric';
    return null;
  }
}
