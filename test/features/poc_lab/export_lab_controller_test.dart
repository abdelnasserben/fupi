import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fupi/core/engine/composition_spec.dart';
import 'package:fupi/core/engine/engine_client.dart';
import 'package:fupi/core/engine/engine_error.dart';
import 'package:fupi/core/engine/media_info.dart';
import 'package:fupi/features/poc_lab/export_lab_controller.dart';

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
      startMs: 0,
      endMs: 3000,
    ),
  ]);

  late List<MethodCall> calls;
  late MockStreamHandlerEventSink eventSink;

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
      return <String, Object?>{'exportId': 'export-1'};
    });
  });

  tearDown(() {
    messenger.setMockStreamHandler(eventChannel, null);
    messenger.setMockMethodCallHandler(methodChannel, null);
  });

  Future<ExportLabController> startedController() async {
    final ExportLabController controller = ExportLabController(EngineClient());
    await pumpEventQueue();
    await controller.start(composition, width: 1080, height: 1920);
    return controller;
  }

  test('start sends the composition and output size', () async {
    final ExportLabController controller = await startedController();

    expect(controller.isRunning, isTrue);
    expect(calls.single.method, 'exportStart');
    expect(calls.single.arguments, <String, Object?>{
      'composition': composition.toMap(),
      'width': 1080,
      'height': 1920,
    });
    controller.dispose();
  });

  test('tracks progress then completion of its export only', () async {
    final ExportLabController controller = await startedController();

    await emit(<String, Object?>{
      'type': 'export.progress',
      'exportId': 'export-1',
      'percent': null,
    });
    expect(controller.percent, isNull);

    await emit(<String, Object?>{
      'type': 'export.progress',
      'exportId': 'export-1',
      'percent': 42,
    });
    await emit(<String, Object?>{
      'type': 'export.progress',
      'exportId': 'other',
      'percent': 90,
    });
    expect(controller.percent, 42);

    await emit(<String, Object?>{
      'type': 'export.completed',
      'exportId': 'export-1',
      'path': '/data/exports/export-1.mp4',
      'sizeBytes': 123456,
      'durationMs': 3000,
    });

    expect(controller.isRunning, isFalse);
    expect(controller.percent, 100);
    expect(controller.result?.path, '/data/exports/export-1.mp4');
    expect(controller.result?.sizeBytes, 123456);
    controller.dispose();
  });

  test('exposes an export.failed event', () async {
    final ExportLabController controller = await startedController();

    await emit(<String, Object?>{
      'type': 'export.failed',
      'exportId': 'export-1',
      'code': 'unsupported_format',
      'message': 'Encoder',
      'details': <String, Object?>{'nativeErrorCode': 4003},
    });

    expect(controller.isRunning, isFalse);
    expect(controller.result, isNull);
    expect(controller.error?.code, EngineErrorCode.unsupportedFormat);
    controller.dispose();
  });

  test('cancel sends the export id and tracks the cancellation', () async {
    final ExportLabController controller = await startedController();

    await controller.cancel();
    await emit(<String, Object?>{
      'type': 'export.cancelled',
      'exportId': 'export-1',
    });

    expect(calls.last.method, 'exportCancel');
    expect(calls.last.arguments, <String, Object?>{'exportId': 'export-1'});
    expect(controller.isRunning, isFalse);
    expect(controller.wasCancelled, isTrue);
    expect(controller.result, isNull);
    controller.dispose();
  });

  test('cancel does nothing without a running export', () async {
    final ExportLabController controller = ExportLabController(EngineClient());
    await pumpEventQueue();

    await controller.cancel();

    expect(calls, isEmpty);
    controller.dispose();
  });

  test('exposes a refused start', () async {
    messenger.setMockMethodCallHandler(methodChannel, (MethodCall call) async {
      throw PlatformException(code: 'busy', message: 'Export running');
    });
    final ExportLabController controller = ExportLabController(EngineClient());
    await pumpEventQueue();

    await controller.start(composition, width: 1080, height: 1920);

    expect(controller.isRunning, isFalse);
    expect(controller.error?.code, EngineErrorCode.busy);
    controller.dispose();
  });

  test('keeps events received before exportStart returns', () async {
    messenger.setMockMethodCallHandler(methodChannel, (MethodCall call) async {
      eventSink.success(<String, Object?>{
        'type': 'export.progress',
        'exportId': 'export-1',
        'percent': 5,
      });
      await pumpEventQueue();
      return <String, Object?>{'exportId': 'export-1'};
    });
    final ExportLabController controller = await startedController();

    expect(controller.percent, 5);
    controller.dispose();
  });
}
