import 'engine_error.dart';

/// Result of the `getEngineInfo` method.
class EngineInfo {
  const EngineInfo({
    required this.contractVersion,
    required this.platform,
    required this.osVersion,
    required this.mediaFramework,
    required this.mediaFrameworkVersion,
  });

  /// Parses the map sent by the engine.
  ///
  /// Throws an [EngineError] with [EngineErrorCode.internal] if a field is
  /// missing or has the wrong type.
  factory EngineInfo.fromMap(Map<Object?, Object?> map) {
    if (map case {
      'contractVersion': final int contractVersion,
      'platform': final String platform,
      'osVersion': final String osVersion,
      'mediaFramework': final String mediaFramework,
      'mediaFrameworkVersion': final String mediaFrameworkVersion,
    }) {
      return EngineInfo(
        contractVersion: contractVersion,
        platform: platform,
        osVersion: osVersion,
        mediaFramework: mediaFramework,
        mediaFrameworkVersion: mediaFrameworkVersion,
      );
    }
    throw EngineError(
      EngineErrorCode.internal,
      'Malformed getEngineInfo result: $map',
    );
  }

  final int contractVersion;
  final String platform;
  final String osVersion;
  final String mediaFramework;
  final String mediaFrameworkVersion;
}
