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
    await tester.tap(find.text('Pick video'));
    await tester.pump();

    expect(find.textContaining('clip.mp4'), findsOneWidget);
    expect(find.textContaining('1080x1920, 12000 ms'), findsOneWidget);
  });

  testWidgets('shows a cancelled selection', (WidgetTester tester) async {
    mockEngine((MethodCall call) async => null);

    await tester.pumpWidget(FupiApp(engineClient: EngineClient()));
    await tester.tap(find.text('Pick video'));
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
    await tester.tap(find.text('Pick video'));
    await tester.pump();

    expect(find.text('Engine error media_unreadable: Corrupt'), findsOneWidget);
  });
}
