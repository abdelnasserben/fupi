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
}
