import 'engine_error.dart';

/// A video selected on the device (docs/ARCHITECTURE.md, section 2.1).
class MediaInfo {
  const MediaInfo({
    required this.uri,
    required this.durationMs,
    required this.width,
    required this.height,
    this.displayName,
  });

  /// Parses the map sent by the engine.
  ///
  /// Throws an [EngineError] with [EngineErrorCode.internal] if a field is
  /// missing or has the wrong type.
  factory MediaInfo.fromMap(Map<Object?, Object?> map) {
    if (map case {
      'uri': final String uri,
      'durationMs': final int durationMs,
      'width': final int width,
      'height': final int height,
      'displayName': final String? displayName,
    }) {
      return MediaInfo(
        uri: uri,
        durationMs: durationMs,
        width: width,
        height: height,
        displayName: displayName,
      );
    }
    throw EngineError(EngineErrorCode.internal, 'Malformed MediaInfo: $map');
  }

  /// content:// URI, never converted to a file path.
  final String uri;
  final int durationMs;

  /// Displayed width, rotation applied.
  final int width;

  /// Displayed height, rotation applied.
  final int height;
  final String? displayName;
}
