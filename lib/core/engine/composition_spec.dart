import 'media_info.dart';

/// One trimmed clip of a [CompositionSpec].
class ClipSpec {
  /// Creates a clip from [startMs] (inclusive) to [endMs] of [media].
  ///
  /// Throws an [ArgumentError] if the bounds are outside the media, the same
  /// rules the engine enforces with `invalid_argument`.
  factory ClipSpec.trimmed(
    MediaInfo media, {
    required int startMs,
    required int endMs,
  }) {
    if (startMs < 0) {
      throw ArgumentError.value(startMs, 'startMs', 'must be >= 0');
    }
    if (endMs <= startMs) {
      throw ArgumentError.value(endMs, 'endMs', 'must be > startMs');
    }
    if (endMs > media.durationMs) {
      throw ArgumentError.value(endMs, 'endMs', 'must be <= media duration');
    }
    return ClipSpec._(
      uri: media.uri,
      mediaDurationMs: media.durationMs,
      startMs: startMs,
      endMs: endMs,
    );
  }

  const ClipSpec._({
    required this.uri,
    required this.mediaDurationMs,
    required this.startMs,
    required this.endMs,
  });

  final String uri;

  /// Full duration of the source media, required by the engine.
  final int mediaDurationMs;
  final int startMs;
  final int endMs;

  int get durationMs => endMs - startMs;

  Map<String, Object?> toMap() => <String, Object?>{
    'uri': uri,
    'mediaDurationMs': mediaDurationMs,
    'startMs': startMs,
    'endMs': endMs,
  };
}

/// Clips played one after another, shared by preview and export
/// (docs/ARCHITECTURE.md, section 2.2).
class CompositionSpec {
  /// Throws an [ArgumentError] if [clips] is empty.
  CompositionSpec(List<ClipSpec> clips)
    : clips = List<ClipSpec>.unmodifiable(clips) {
    if (clips.isEmpty) {
      throw ArgumentError.value(clips, 'clips', 'must not be empty');
    }
  }

  final List<ClipSpec> clips;

  int get durationMs =>
      clips.fold(0, (int total, ClipSpec clip) => total + clip.durationMs);

  Map<String, Object?> toMap() => <String, Object?>{
    'clips': <Map<String, Object?>>[
      for (final ClipSpec clip in clips) clip.toMap(),
    ],
  };
}
