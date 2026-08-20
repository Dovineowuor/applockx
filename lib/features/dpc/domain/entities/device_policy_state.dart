import 'package:equatable/equatable.dart';

enum ProvisioningMethod { adb, qrCode, none }

/// Device Policy Controller state — reflects whether AppLockX is running
/// as Device Owner under Android Enterprise provisioning.
class DevicePolicyState extends Equatable {
  final bool isDeviceOwner;
  final bool uninstallProtectionEnabled;
  final ProvisioningMethod provisioningMethod;
  final List<String> restrictedPackages;

  const DevicePolicyState({
    this.isDeviceOwner = false,
    this.uninstallProtectionEnabled = false,
    this.provisioningMethod = ProvisioningMethod.none,
    this.restrictedPackages = const [],
  });

  DevicePolicyState copyWith({
    bool? isDeviceOwner,
    bool? uninstallProtectionEnabled,
    ProvisioningMethod? provisioningMethod,
    List<String>? restrictedPackages,
  }) {
    return DevicePolicyState(
      isDeviceOwner: isDeviceOwner ?? this.isDeviceOwner,
      uninstallProtectionEnabled:
          uninstallProtectionEnabled ?? this.uninstallProtectionEnabled,
      provisioningMethod: provisioningMethod ?? this.provisioningMethod,
      restrictedPackages: restrictedPackages ?? this.restrictedPackages,
    );
  }

  @override
  List<Object?> get props =>
      [isDeviceOwner, uninstallProtectionEnabled, provisioningMethod, restrictedPackages];
}
