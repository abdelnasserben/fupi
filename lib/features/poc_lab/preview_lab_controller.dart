import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/engine/composition_spec.dart';
import '../../core/engine/engine_client.dart';
import '../../core/engine/engine_error.dart';
import '../../core/engine/engine_event.dart';

/// Drives the single engine preview of the P0 lab and exposes its state.
class PreviewLabController extends ChangeNotifier {
  PreviewLabController(this._engine) {
    _subscription = _engine.events.listen(_onEvent);
  }

  final EngineClient _engine;
  late final StreamSubscription<EngineEvent> _subscription;

  /// Events received while `previewCreate` is pending, before the texture id
  /// is known. The engine may emit the first state change during creation.
  final List<PreviewEvent> _earlyEvents = <PreviewEvent>[];

  bool _disposed = false;
  bool _isOpening = false;
  int? _textureId;
  double? _aspectRatio;
  PreviewPlaybackState _state = PreviewPlaybackState.idle;
  bool _isPlaying = false;
  int? _durationMs;
  int _positionMs = 0;
  EngineError? _error;

  bool get isOpening => _isOpening;
  int? get textureId => _textureId;
  double? get aspectRatio => _aspectRatio;
  PreviewPlaybackState get state => _state;
  bool get isPlaying => _isPlaying;
  int? get durationMs => _durationMs;
  int get positionMs => _positionMs;
  EngineError? get error => _error;

  /// Replaces the current preview with one of [composition].
  Future<void> open(
    CompositionSpec composition, {
    required int width,
    required int height,
  }) async {
    await close();
    _isOpening = true;
    _error = null;
    _notify();
    try {
      final int textureId = await _engine.previewCreate(
        composition,
        width: width,
        height: height,
      );
      _textureId = textureId;
      _aspectRatio = width / height;
      for (final PreviewEvent event in _earlyEvents) {
        if (event.textureId == textureId) {
          _apply(event);
        }
      }
    } on EngineError catch (error) {
      _error = error;
    } finally {
      _earlyEvents.clear();
      _isOpening = false;
      _notify();
    }
  }

  Future<void> togglePlay() =>
      _run(_isPlaying ? _engine.previewPause : _engine.previewPlay);

  Future<void> seekTo(int positionMs) =>
      _run(() => _engine.previewSeekTo(positionMs));

  /// Releases the current preview, if any.
  Future<void> close() async {
    if (_textureId == null) {
      return;
    }
    _textureId = null;
    _aspectRatio = null;
    _state = PreviewPlaybackState.idle;
    _isPlaying = false;
    _durationMs = null;
    _positionMs = 0;
    _notify();
    await _run(_engine.previewDispose);
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_subscription.cancel());
    if (_textureId != null) {
      unawaited(
        _engine.previewDispose().catchError((Object error) {
          debugPrint('previewDispose failed on dispose: $error');
        }),
      );
    }
    super.dispose();
  }

  Future<void> _run(Future<void> Function() command) async {
    try {
      await command();
    } on EngineError catch (error) {
      _error = error;
      _notify();
    }
  }

  void _onEvent(EngineEvent event) {
    if (event is! PreviewEvent) {
      return;
    }
    if (_isOpening) {
      _earlyEvents.add(event);
      return;
    }
    if (event.textureId != _textureId) {
      return;
    }
    _apply(event);
    _notify();
  }

  void _apply(PreviewEvent event) {
    switch (event) {
      case PreviewStateEvent():
        _state = event.state;
        _isPlaying = event.isPlaying;
        _durationMs = event.durationMs ?? _durationMs;
      case PreviewPositionEvent():
        _positionMs = event.positionMs;
      case PreviewFailedEvent():
        _error = event.error;
    }
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }
}
