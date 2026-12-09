import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fupi/app/fupi_app.dart';
import 'package:fupi/core/engine/engine_client.dart';

void main() {
  const MethodChannel channel = MethodChannel(EngineClient.methodChannelName);

  void mockEngine(Future<Object?>? Function(MethodCall call)? handler) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, handler);
  }

  tearDown(() => mockEngine(null));

  testWidgets('shows engine info', (WidgetTester tester) async {
    mockEngine((MethodCall call) async {
      return <String, Object?>{
        'contractVersion': 1,
        'platform': 'android',
        'osVersion': '17',
        'mediaFramework': 'media3',
        'mediaFrameworkVersion': '1.11.1',
      };
    });

    await tester.pumpWidget(FupiApp(engineClient: EngineClient()));
    await tester.pump();

    expect(find.textContaining('Contract v1'), findsOneWidget);
    expect(find.textContaining('media3 1.11.1'), findsOneWidget);
  });

  testWidgets('shows a structured engine error', (WidgetTester tester) async {
    mockEngine((MethodCall call) async {
      throw PlatformException(code: 'internal', message: 'Boom');
    });

    await tester.pumpWidget(FupiApp(engineClient: EngineClient()));
    await tester.pump();

    expect(find.text('Engine error internal: Boom'), findsOneWidget);
  });

  testWidgets('shows the picked video', (WidgetTester tester) async {
    mockEngine((MethodCall call) async {
      if (call.method == 'pickVideo') {
        return <String, Object?>{
          'uri': 'content://media/video/1',
          'durationMs': 12000,
          'width': 1080,
          'height': 1920,
          'displayName': 'clip.mp4',
        };
      }
      return null;
    });

    await tester.pumpWidget(FupiApp(engineClient: EngineClient()));
    await tester.tap(find.text('Pick video 1'));
    await tester.pump();

    expect(find.textContaining('clip.mp4'), findsOneWidget);
    expect(find.textContaining('1080x1920, 12000 ms'), findsOneWidget);
  });

  testWidgets('shows a cancelled selection', (WidgetTester tester) async {
    mockEngine((MethodCall call) async => null);

    await tester.pumpWidget(FupiApp(engineClient: EngineClient()));
    await tester.tap(find.text('Pick video 1'));
    await tester.pump();

    expect(find.text('Selection cancelled'), findsOneWidget);
  });

  testWidgets('shows a picker error', (WidgetTester tester) async {
    mockEngine((MethodCall call) async {
      if (call.method == 'pickVideo') {
        throw PlatformException(code: 'media_unreadable', message: 'Corrupt');
      }
      return null;
    });

    await tester.pumpWidget(FupiApp(engineClient: EngineClient()));
    await tester.tap(find.text('Pick video 1'));
    await tester.pump();

    expect(find.text('Engine error media_unreadable: Corrupt'), findsOneWidget);
  });

  testWidgets('previews two clips at the size of the first video', (
    WidgetTester tester,
  ) async {
    final List<MethodCall> calls = <MethodCall>[];
    mockEngine((MethodCall call) async {
      calls.add(call);
      return switch (call.method) {
        'pickVideo' => <String, Object?>{
          'uri': 'content://media/video/1',
          'durationMs': 15000,
          'width': 1080,
          'height': 1920,
          'displayName': 'clip.mp4',
        },
        'previewCreate' => <String, Object?>{'textureId': 7},
        _ => null,
      };
    });

    await tester.pumpWidget(FupiApp(engineClient: EngineClient()));
    await tester.tap(find.text('Pick video 1'));
    await tester.pump();
    await tester.tap(find.text('Preview 2 clips'));
    await tester.pump();

    final MethodCall create = calls.firstWhere(
      (MethodCall call) => call.method == 'previewCreate',
    );
    expect(create.arguments, <String, Object?>{
      'composition': <String, Object?>{
        'clips': <Map<String, Object?>>[
          <String, Object?>{
            'uri': 'content://media/video/1',
            'mediaDurationMs': 15000,
            'startMs': 3750,
            'endMs': 6750,
          },
          <String, Object?>{
            'uri': 'content://media/video/1',
            'mediaDurationMs': 15000,
            'startMs': 3750,
            'endMs': 6750,
          },
        ],
      },
      'width': 1080,
      'height': 1920,
    });
    expect(find.text('3750-6750 ms + 3750-6750 ms = 6000 ms'), findsOneWidget);
  });
}
