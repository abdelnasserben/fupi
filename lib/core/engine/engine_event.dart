import 'engine_error.dart';

/// Player state reported by `preview.state`.
enum PreviewPlaybackState {
  idle,
  buffering,
  ready,
  ended;

  static PreviewPlaybackState? tryParse(String value) {
    for (final PreviewPlaybackState state in values) {
      if (state.name == value) {
        return state;
      }
    }
    return null;
  }
}

/// An event of the engine stream (docs/ARCHITECTURE.md, section 4).
sealed class EngineEvent {
  const EngineEvent();

  /// Parses a raw event, or returns `null` if its type is unknown or a field
  /// is missing or mistyped.
  static EngineEvent? tryParse(Object? raw) {
    return switch (raw) {
      {
        'type': 'preview.state',
        'textureId': final int textureId,
        'state': final String state,
        'isPlaying': final bool isPlaying,
        'durationMs': final int? durationMs,
      } =>
        switch (PreviewPlaybackState.tryParse(state)) {
          null => null,
          final PreviewPlaybackState parsed => PreviewStateEvent(
            textureId: textureId,
            state: parsed,
            isPlaying: isPlaying,
            durationMs: durationMs,
          ),
        },
      {
        'type': 'preview.position',
        'textureId': final int textureId,
        'positionMs': final int positionMs,
      } =>
        PreviewPositionEvent(textureId: textureId, positionMs: positionMs),
      {
        'type': 'preview.failed',
        'textureId': final int textureId,
        'code': final String code,
        'message': final String? message,
      } =>
        PreviewFailedEvent(
          textureId: textureId,
          error: EngineError.fromWire(code, message, raw['details']),
        ),
      {
        'type': 'export.progress',
        'exportId': final String exportId,
        'percent': final int? percent,
      } =>
        ExportProgressEvent(exportId: exportId, percent: percent),
      {
        'type': 'export.completed',
        'exportId': final String exportId,
        'path': final String path,
        'sizeBytes': final int sizeBytes,
        'durationMs': final int durationMs,
      } =>
        ExportCompletedEvent(
          exportId: exportId,
          path: path,
          sizeBytes: sizeBytes,
          durationMs: durationMs,
        ),
      {'type': 'export.cancelled', 'exportId': final String exportId} =>
        ExportCancelledEvent(exportId: exportId),
      {
        'type': 'export.failed',
        'exportId': final String exportId,
        'code': final String code,
        'message': final String? message,
      } =>
        ExportFailedEvent(
          exportId: exportId,
          error: EngineError.fromWire(code, message, raw['details']),
        ),
      _ => null,
    };
  }
}

/// Events about the preview rendered into texture [textureId].
sealed class PreviewEvent extends EngineEvent {
  const PreviewEvent({required this.textureId});

  final int textureId;
}

class PreviewStateEvent extends PreviewEvent {
  const PreviewStateEvent({
    required super.textureId,
    required this.state,
    required this.isPlaying,
    this.durationMs,
  });

  final PreviewPlaybackState state;
  final bool isPlaying;

  /// Duration of the whole composition, `null` until known.
  final int? durationMs;
}

class PreviewPositionEvent extends PreviewEvent {
  const PreviewPositionEvent({
    required super.textureId,
    required this.positionMs,
  });

  /// Position within the whole composition.
  final int positionMs;
}

/// The player is unusable after this event: dispose the preview.
class PreviewFailedEvent extends PreviewEvent {
  const PreviewFailedEvent({required super.textureId, required this.error});

  final EngineError error;
}

/// Events about the export [exportId].
sealed class ExportEvent extends EngineEvent {
  const ExportEvent({required this.exportId});

  final String exportId;
}

class ExportProgressEvent extends ExportEvent {
  const ExportProgressEvent({required super.exportId, this.percent});

  /// From 0 to 100, `null` while Media3 cannot estimate it.
  final int? percent;
}

/// The export ended with a playable file.
class ExportCompletedEvent extends ExportEvent {
  const ExportCompletedEvent({
    required super.exportId,
    required this.path,
    required this.sizeBytes,
    required this.durationMs,
  });

  /// App-private path, exposed in P0 only for checks with `adb pull`.
  final String path;
  final int sizeBytes;
  final int durationMs;
}

/// The export was cancelled. Its partial file is already deleted.
class ExportCancelledEvent extends ExportEvent {
  const ExportCancelledEvent({required super.exportId});
}

/// The export failed. Its partial file is already deleted.
class ExportFailedEvent extends ExportEvent {
  const ExportFailedEvent({required super.exportId, required this.error});

  final EngineError error;
}
