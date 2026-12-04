enum MediaPlatform { android, ios }

final class MediaId implements Comparable<MediaId> {
  const MediaId({
    required this.platform,
    required this.nativeId,
    this.volume = '',
  });

  final MediaPlatform platform;
  final String nativeId;

  /// Canonical volume name, or the empty string on platforms without volumes.
  final String volume;

  @override
  int compareTo(MediaId other) {
    final byPlatform = platform.index.compareTo(other.platform.index);
    if (byPlatform != 0) return byPlatform;

    final byVolume = volume.compareTo(other.volume);
    if (byVolume != 0) return byVolume;

    return nativeId.compareTo(other.nativeId);
  }

  @override
  bool operator ==(Object other) =>
      other is MediaId &&
      platform == other.platform &&
      nativeId == other.nativeId &&
      volume == other.volume;

  @override
  int get hashCode => Object.hash(platform, nativeId, volume);
}
