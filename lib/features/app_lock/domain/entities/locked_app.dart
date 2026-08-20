import 'package:equatable/equatable.dart';

enum AppLockMode { pinOnly, biometricOnly, either, timeBased }

class LockedApp extends Equatable {
  final String packageName;
  final String displayName;
  final bool isLocked;
  final AppLockMode mode;
  final DateTime? lastUnlockedAt;

  const LockedApp({
    required this.packageName,
    required this.displayName,
    this.isLocked = false,
    this.mode = AppLockMode.either,
    this.lastUnlockedAt,
  });

  LockedApp copyWith({bool? isLocked, AppLockMode? mode, DateTime? lastUnlockedAt}) {
    return LockedApp(
      packageName: packageName,
      displayName: displayName,
      isLocked: isLocked ?? this.isLocked,
      mode: mode ?? this.mode,
      lastUnlockedAt: lastUnlockedAt ?? this.lastUnlockedAt,
    );
  }

  @override
  List<Object?> get props => [packageName, displayName, isLocked, mode, lastUnlockedAt];
}
