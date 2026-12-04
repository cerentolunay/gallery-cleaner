import 'media_id.dart';

final class MediaRef {
  MediaRef({
    required this.id,
    DateTime? capturedAt,
    this.width,
    this.height,
    this.bytes,
    this.isFavorite,
  }) : capturedAt = capturedAt?.toUtc();

  final MediaId id;
  final DateTime? capturedAt;
  final int? width;
  final int? height;
  final int? bytes;
  final bool? isFavorite;
}
