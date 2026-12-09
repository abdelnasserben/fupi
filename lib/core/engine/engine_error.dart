import 'package:flutter/services.dart';

/// Error codes of the engine channel contract (docs/ARCHITECTURE.md, section 5).
enum EngineErrorCode {
  invalidArgument('invalid_argument'),
  invalidState('invalid_state'),
  busy('busy'),
  noActivity('no_activity'),
  mediaUnreadable('media_unreadable'),
  unsupportedFormat('unsupported_format'),
  insufficientStorage('insufficient_storage'),
  exportFailed('export_failed'),
  previewFailed('preview_failed'),
  internal('internal');

  const EngineErrorCode(this.wireValue);

  /// Value sent over the channel.
  final String wireValue;

  /// Returns the code matching [wireValue], or `null` if it is unknown.
  static EngineErrorCode? tryParse(String wireValue) {
    for (final EngineErrorCode code in values) {
      if (code.wireValue == wireValue) {
        return code;
      }
    }
    return null;
  }
}

/// A structured failure reported by the native engine.
class EngineError implements Exception {
  const EngineError(this.code, this.message, {this.details});

  /// Converts a [PlatformException] raised by the engine.
  factory EngineError.fromPlatformException(PlatformException exception) =>
      EngineError.fromWire(
        exception.code,
        exception.message,
        exception.details,
      );

  /// Builds an error from the `code`, `message` and `details` channel fields.
  ///
  /// An unknown code, for instance from a newer engine, becomes
  /// [EngineErrorCode.internal] and the original code is kept in [message].
  factory EngineError.fromWire(
    String wireCode,
    String? wireMessage,
    Object? details,
  ) {
    final EngineErrorCode? code = EngineErrorCode.tryParse(wireCode);
    final String message = wireMessage ?? 'No message';
    return EngineError(
      code ?? EngineErrorCode.internal,
      code == null
          ? 'Unknown engine error code "$wireCode": $message'
          : message,
      details: details is Map<Object?, Object?>
          ? <String, Object?>{
              for (final MapEntry<Object?, Object?> entry in details.entries)
                '${entry.key}': entry.value,
            }
          : null,
    );
  }

  final EngineErrorCode code;

  /// Technical message for logs, never shown as is to the user.
  final String message;

  final Map<String, Object?>? details;

  @override
  String toString() => 'EngineError(${code.wireValue}): $message';
}
