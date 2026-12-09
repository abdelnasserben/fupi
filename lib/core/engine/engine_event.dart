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
