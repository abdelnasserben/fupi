import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fupi/core/engine/engine_client.dart';
import 'package:fupi/core/engine/engine_error.dart';
import 'package:fupi/core/engine/engine_info.dart';
import 'package:fupi/core/engine/media_info.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const MethodChannel channel = MethodChannel(EngineClient.methodChannelName);
  final TestDefaultBinaryMessenger messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void mockEngine(Future<Object?>? Function(MethodCall call)? handler) {
    messenger.setMockMethodCallHandler(channel, handler);
  }

  tearDown(() => mockEngine(null));

  Matcher isEngineError(EngineErrorCode code) =>
      isA<EngineError>().having((EngineError e) => e.code, 'code', code);

  group('getEngineInfo', () {
    test('parses a valid result', () async {
      mockEngine((MethodCall call) async {
        expect(call.method, 'getEngineInfo');
        return <String, Object?>{
          'contractVersion': 1,
          'platform': 'android',
          'osVersion': '17',
          'mediaFramework': 'media3',
          'mediaFrameworkVersion': '1.11.1',
        };
      });

      final EngineInfo info = await EngineClient().getEngineInfo();

      expect(info.contractVersion, 1);
      expect(info.platform, 'android');
      expect(info.osVersion, '17');
      expect(info.mediaFramework, 'media3');
      expect(info.mediaFrameworkVersion, '1.11.1');
    });

    test('converts a native error into an EngineError', () async {
      mockEngine((MethodCall call) async {
        throw PlatformException(code: 'internal', message: 'Boom');
      });

      await expectLater(
        EngineClient().getEngineInfo(),
        throwsA(isEngineError(EngineErrorCode.internal)),
      );
    });

    test('reports a missing engine as internal', () async {
      await expectLater(
        EngineClient().getEngineInfo(),
        throwsA(isEngineError(EngineErrorCode.internal)),
      );
    });

    test('rejects a malformed result', () async {
      mockEngine((MethodCall call) async {
        return <String, Object?>{'contractVersion': '1'};
      });

      await expectLater(
        EngineClient().getEngineInfo(),
        throwsA(isEngineError(EngineErrorCode.internal)),
      );
    });

    test('rejects a null result', () async {
      mockEngine((MethodCall call) async => null);

      await expectLater(
        EngineClient().getEngineInfo(),
        throwsA(isEngineError(EngineErrorCode.internal)),
      );
    });
  });

  group('pickVideo', () {
    test('returns null when the user cancels', () async {
      mockEngine((MethodCall call) async {
        expect(call.method, 'pickVideo');
        return null;
      });

      expect(await EngineClient().pickVideo(), isNull);
    });

    test('parses the selected media', () async {
      mockEngine((MethodCall call) async {
        return <String, Object?>{
          'uri': 'content://media/video/1',
          'durationMs': 12000,
          'width': 1080,
          'height': 1920,
          'displayName': null,
        };
      });

      final MediaInfo? media = await EngineClient().pickVideo();

      expect(media, isNotNull);
      expect(media!.uri, 'content://media/video/1');
      expect(media.durationMs, 12000);
      expect(media.width, 1080);
      expect(media.height, 1920);
      expect(media.displayName, isNull);
    });

    test('converts a busy error', () async {
      mockEngine((MethodCall call) async {
        throw PlatformException(code: 'busy', message: 'Picker open');
      });

      await expectLater(
        EngineClient().pickVideo(),
        throwsA(isEngineError(EngineErrorCode.busy)),
      );
    });

    test('rejects a malformed result', () async {
      mockEngine((MethodCall call) async => <String, Object?>{'uri': 1});

      await expectLater(
        EngineClient().pickVideo(),
        throwsA(isEngineError(EngineErrorCode.internal)),
      );
    });
  });
}
