import 'package:equatable/equatable.dart';

enum ProtectedFileType { image, video, document, other }

/// A file placed under AppLockX's protected vault. Actual bytes are
/// expected to live in app-scoped encrypted storage (AES-256-GCM,
/// Android Keystore-backed) per the FSD's Security section; this entity
/// models only the metadata surfaced to the UI.
class ProtectedFile extends Equatable {
  final String id;
  final String fileName;
  final ProtectedFileType type;
  final int sizeBytes;
  final DateTime addedAt;
  final bool encrypted;

  const ProtectedFile({
    required this.id,
    required this.fileName,
    required this.type,
    required this.sizeBytes,
    required this.addedAt,
    this.encrypted = true,
  });

  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  List<Object?> get props => [id, fileName, type, sizeBytes, addedAt, encrypted];
}
