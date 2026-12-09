import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/engine/composition_spec.dart';
import '../../core/engine/engine_client.dart';
import '../../core/engine/engine_error.dart';
import '../../core/engine/engine_event.dart';

/// Drives the single engine export of the P0 lab and exposes its state.
class ExportLabController extends ChangeNotifier {
  ExportLabController(this._engine) {
    _subscription = _engine.events.listen(_onEvent);
  }

  final EngineClient _engine;
  late final StreamSubscription<EngineEvent> _subscription;

  /// Events received while `exportStart` is pending, before the id is known.
  final List<ExportEvent> _earlyEvents = <ExportEvent>[];

  bool _disposed = false;
  bool _isStarting = false;
  String? _exportId;
  int? _percent;
  ExportCompletedEvent? _result;
  EngineError? _error;

  /// Whether an export is starting or running.
  bool get isRunning => _isStarting || _exportId != null;
  int? get percent => _percent;
  ExportCompletedEvent? get result => _result;
  EngineError? get error => _error;

  Future<void> start(
    CompositionSpec composition, {
    required int width,
    required int height,
  }) async {
    _isStarting = true;
    _percent = null;
    _result = null;
    _error = null;
    _notify();
    try {
      final String exportId = await _engine.exportStart(
        composition,
        width: width,
        height: height,
      );
      _exportId = exportId;
      for (final ExportEvent event in _earlyEvents) {
        if (event.exportId == exportId) {
          _apply(event);
        }
      }
    } on EngineError catch (error) {
      _error = error;
    } finally {
      _earlyEvents.clear();
      _isStarting = false;
      _notify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_subscription.cancel());
    super.dispose();
  }

  void _onEvent(EngineEvent event) {
    if (event is! ExportEvent) {
      return;
    }
    if (_isStarting) {
      _earlyEvents.add(event);
      return;
    }
    if (event.exportId != _exportId) {
      return;
    }
    _apply(event);
    _notify();
  }

  void _apply(ExportEvent event) {
    switch (event) {
      case ExportProgressEvent():
        _percent = event.percent ?? _percent;
      case ExportCompletedEvent():
        _exportId = null;
        _percent = 100;
        _result = event;
      case ExportFailedEvent():
        _exportId = null;
        _error = event.error;
    }
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }
}
