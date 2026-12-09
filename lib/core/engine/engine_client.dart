import 'package:flutter/services.dart';

import 'engine_error.dart';
import 'engine_info.dart';
import 'media_info.dart';

/// Single entry point to the native engine channels (docs/ARCHITECTURE.md).
///
/// Every failure surfaces as an [EngineError].
class EngineClient {
  EngineClient({MethodChannel? methodChannel})
    : _methodChannel = methodChannel ?? const MethodChannel(methodChannelName);

  static const String methodChannelName = 'com.imaratech.fupi/engine';

  final MethodChannel _methodChannel;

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
}
