import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'composition_spec.dart';
import 'engine_error.dart';
import 'engine_event.dart';
import 'engine_info.dart';
import 'media_info.dart';

/// Single entry point to the native engine channels (docs/ARCHITECTURE.md).
///
/// Every command failure surfaces as an [EngineError].
class EngineClient {
  EngineClient({MethodChannel? methodChannel, EventChannel? eventChannel})
    : _methodChannel = methodChannel ?? const MethodChannel(methodChannelName),
      _eventChannel = eventChannel ?? const EventChannel(eventChannelName);

  static const String methodChannelName = 'com.imaratech.fupi/engine';
  static const String eventChannelName = 'com.imaratech.fupi/engine/events';

  final MethodChannel _methodChannel;
  final EventChannel _eventChannel;

  /// Engine events, shared by every listener.
  ///
  /// Listen before sending the commands they relate to: the engine drops
  /// events while nobody listens. Unknown or malformed events are skipped.
  late final Stream<EngineEvent> events = _eventChannel
      .receiveBroadcastStream()
      .expand(_parseEvent);

  Future<EngineInfo> getEngineInfo() async {
    final Object? result = await _invoke('getEngineInfo');
    if (result case final Map<Object?, Object?> map) {
      return EngineInfo.fromMap(map);
    }
    throw EngineError(
      EngineErrorCode.internal,
      'Unexpected getEngineInfo result: $result',
    );
  }

  /// Opens the system video picker. Returns `null` if the user cancels.
  Future<MediaInfo?> pickVideo() async {
    final Object? result = await _invoke('pickVideo');
    return switch (result) {
      null => null,
      final Map<Object?, Object?> map => MediaInfo.fromMap(map),
      _ => throw EngineError(
        EngineErrorCode.internal,
        'Unexpected pickVideo result: $result',
      ),
    };
  }

  /// Creates a paused preview of [composition] rendered at [width]x[height].
  ///
  /// Returns the id of the texture to display with a `Texture` widget.
  Future<int> previewCreate(
    CompositionSpec composition, {
    required int width,
    required int height,
  }) async {
    final Object? result = await _invoke('previewCreate', <String, Object?>{
      'composition': composition.toMap(),
      'width': width,
      'height': height,
    });
    if (result case {'textureId': final int textureId}) {
      return textureId;
    }
    throw EngineError(
      EngineErrorCode.internal,
      'Unexpected previewCreate result: $result',
    );
  }

  Future<void> previewPlay() async {
    await _invoke('previewPlay');
  }

  Future<void> previewPause() async {
    await _invoke('previewPause');
  }

  /// Seeks within the whole composition.
  Future<void> previewSeekTo(int positionMs) async {
    await _invoke('previewSeekTo', <String, Object?>{'positionMs': positionMs});
  }

  /// Releases the preview. No effect if there is none.
  Future<void> previewDispose() async {
    await _invoke('previewDispose');
  }

  /// Starts exporting [composition] at [width]x[height] to an MP4 file.
  ///
  /// Returns the export id. Progress and outcome arrive as [ExportEvent]s.
  Future<String> exportStart(
    CompositionSpec composition, {
    required int width,
    required int height,
  }) async {
    final Object? result = await _invoke('exportStart', <String, Object?>{
      'composition': composition.toMap(),
      'width': width,
      'height': height,
    });
    if (result case {'exportId': final String exportId}) {
      return exportId;
    }
    throw EngineError(
      EngineErrorCode.internal,
      'Unexpected exportStart result: $result',
    );
  }

  /// Cancels the export [exportId]. No effect if it already ended.
  ///
  /// [ExportCancelledEvent] follows once the partial file is deleted.
  Future<void> exportCancel(String exportId) async {
    await _invoke('exportCancel', <String, Object?>{'exportId': exportId});
  }

  Future<Object?> _invoke(String method, [Object? arguments]) async {
    try {
      return await _methodChannel.invokeMethod<Object?>(method, arguments);
    } on PlatformException catch (exception) {
      throw EngineError.fromPlatformException(exception);
    } on MissingPluginException catch (exception) {
      throw EngineError(
        EngineErrorCode.internal,
        'Engine does not implement "$method": ${exception.message}',
      );
    }
  }

  static Iterable<EngineEvent> _parseEvent(Object? raw) {
    final EngineEvent? event = EngineEvent.tryParse(raw);
    if (event == null) {
      debugPrint('Skipped unknown or malformed engine event: $raw');
      return const <EngineEvent>[];
    }
    return <EngineEvent>[event];
  }
}
