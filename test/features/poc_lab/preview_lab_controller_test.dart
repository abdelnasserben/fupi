import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fupi/core/engine/composition_spec.dart';
import 'package:fupi/core/engine/engine_client.dart';
import 'package:fupi/core/engine/engine_error.dart';
import 'package:fupi/core/engine/engine_event.dart';
import 'package:fupi/core/engine/media_info.dart';
import 'package:fupi/features/poc_lab/preview_lab_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const MethodChannel methodChannel = MethodChannel(
    EngineClient.methodChannelName,
  );
  const EventChannel eventChannel = EventChannel(EngineClient.eventChannelName);
  final TestDefaultBinaryMessenger messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  final CompositionSpec composition = CompositionSpec(<ClipSpec>[
    ClipSpec.trimmed(
      const MediaInfo(
        uri: 'content://media/video/1',
        durationMs: 15000,
        width: 1080,
        height: 1920,
      ),
      startMs: 3750,
      endMs: 11250,
    ),
  ]);

  late List<MethodCall> calls;
  late MockStreamHandlerEventSink eventSink;

  /// Sends a raw engine event and lets the stream deliver it.
  Future<void> emit(Map<String, Object?> event) async {
    eventSink.success(event);
    await pumpEventQueue();
  }

  setUp(() {
    calls = <MethodCall>[];
    messenger.setMockStreamHandler(
      eventChannel,
      MockStreamHandler.inline(
        onListen: (Object? arguments, MockStreamHandlerEventSink sink) {
          eventSink = sink;
        },
      ),
    );
    messenger.setMockMethodCallHandler(methodChannel, (MethodCall call) async {
      calls.add(call);
      if (call.method == 'previewCreate') {
        return <String, Object?>{'textureId': 7};
      }
      return null;
    });
  });

  tearDown(() {
    messenger.setMockStreamHandler(eventChannel, null);
    messenger.setMockMethodCallHandler(methodChannel, null);
  });

  test('open sends the composition and output size', () async {
    final PreviewLabController controller = PreviewLabController(
      EngineClient(),
    );
    await pumpEventQueue();

    await controller.open(composition, width: 1080, height: 1920);

    expect(controller.textureId, 7);
    expect(controller.aspectRatio, 1080 / 1920);
    expect(calls.single.method, 'previewCreate');
    expect(calls.single.arguments, <String, Object?>{
      'composition': composition.toMap(),
      'width': 1080,
      'height': 1920,
    });
    controller.dispose();
  });

  test('applies events of its texture only', () async {
    final PreviewLabController controller = PreviewLabController(
      EngineClient(),
    );
    await pumpEventQueue();
    await controller.open(composition, width: 1080, height: 1920);

    await emit(<String, Object?>{
      'type': 'preview.state',
      'textureId': 7,
      'state': 'ready',
      'isPlaying': true,
      'durationMs': 7500,
    });
    await emit(<String, Object?>{
      'type': 'preview.position',
      'textureId': 99,
      'positionMs': 5000,
    });
    await emit(<String, Object?>{
      'type': 'preview.position',
      'textureId': 7,
      'positionMs': 1200,
    });

    expect(controller.state, PreviewPlaybackState.ready);
    expect(controller.isPlaying, isTrue);
    expect(controller.durationMs, 7500);
    expect(controller.positionMs, 1200);
    controller.dispose();
  });

  test('keeps events received before previewCreate returns', () async {
    messenger.setMockMethodCallHandler(methodChannel, (MethodCall call) async {
      eventSink.success(<String, Object?>{
        'type': 'preview.state',
        'textureId': 7,
        'state': 'buffering',
        'isPlaying': false,
        'durationMs': 7500,
      });
      await pumpEventQueue();
      return <String, Object?>{'textureId': 7};
    });
    final PreviewLabController controller = PreviewLabController(
      EngineClient(),
    );
    await pumpEventQueue();

    await controller.open(composition, width: 1080, height: 1920);

    expect(controller.state, PreviewPlaybackState.buffering);
    expect(controller.durationMs, 7500);
    controller.dispose();
  });

  test('togglePlay sends play then pause', () async {
    final PreviewLabController controller = PreviewLabController(
      EngineClient(),
    );
    await pumpEventQueue();
    await controller.open(composition, width: 1080, height: 1920);

    await controller.togglePlay();
    await emit(<String, Object?>{
      'type': 'preview.state',
      'textureId': 7,
      'state': 'ready',
      'isPlaying': true,
      'durationMs': 7500,
    });
    await controller.togglePlay();

    expect(calls.map((MethodCall call) => call.method), <String>[
      'previewCreate',
      'previewPlay',
      'previewPause',
    ]);
    controller.dispose();
  });

  test('exposes command and playback errors', () async {
    messenger.setMockMethodCallHandler(methodChannel, (MethodCall call) async {
      throw PlatformException(code: 'busy', message: 'Preview exists');
    });
    final PreviewLabController controller = PreviewLabController(
      EngineClient(),
    );
    await pumpEventQueue();

    await controller.open(composition, width: 1080, height: 1920);

    expect(controller.textureId, isNull);
    expect(controller.error?.code, EngineErrorCode.busy);
    controller.dispose();
  });

  test('exposes a preview.failed event', () async {
    final PreviewLabController controller = PreviewLabController(
      EngineClient(),
    );
    await pumpEventQueue();
    await controller.open(composition, width: 1080, height: 1920);

    await emit(<String, Object?>{
      'type': 'preview.failed',
      'textureId': 7,
      'code': 'unsupported_format',
      'message': 'Decoder',
    });

    expect(controller.error?.code, EngineErrorCode.unsupportedFormat);
    controller.dispose();
  });

  test('close and dispose release the engine preview', () async {
    final PreviewLabController controller = PreviewLabController(
      EngineClient(),
    );
    await pumpEventQueue();
    await controller.open(composition, width: 1080, height: 1920);

    await controller.close();

    expect(controller.textureId, isNull);
    expect(calls.last.method, 'previewDispose');

    await controller.open(composition, width: 1080, height: 1920);
    controller.dispose();
    await pumpEventQueue();

    expect(calls.last.method, 'previewDispose');
  });
}
