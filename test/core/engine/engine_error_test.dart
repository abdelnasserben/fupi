import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fupi/core/engine/engine_error.dart';

void main() {
  group('EngineErrorCode', () {
    test('wire values match the contract', () {
      expect(
        EngineErrorCode.values.map((EngineErrorCode c) => c.wireValue),
        <String>[
          'invalid_argument',
          'invalid_state',
          'busy',
          'no_activity',
          'media_unreadable',
          'unsupported_format',
          'insufficient_storage',
          'export_failed',
          'preview_failed',
          'internal',
        ],
      );
    });

    test('tryParse round-trips every code', () {
      for (final EngineErrorCode code in EngineErrorCode.values) {
        expect(EngineErrorCode.tryParse(code.wireValue), code);
      }
    });

    test('tryParse returns null for an unknown code', () {
      expect(EngineErrorCode.tryParse('future_code'), isNull);
    });
  });

  group('EngineError.fromPlatformException', () {
    test('keeps a known code, message and details', () {
      final EngineError error = EngineError.fromPlatformException(
        PlatformException(
          code: 'media_unreadable',
          message: 'File not found',
          details: <Object?, Object?>{'nativeErrorCode': 2005},
        ),
      );

      expect(error.code, EngineErrorCode.mediaUnreadable);
      expect(error.message, 'File not found');
      expect(error.details, <String, Object?>{'nativeErrorCode': 2005});
    });

    test('maps an unknown code to internal and keeps the original', () {
      final EngineError error = EngineError.fromPlatformException(
        PlatformException(code: 'future_code', message: 'Boom'),
      );

      expect(error.code, EngineErrorCode.internal);
      expect(error.message, contains('future_code'));
      expect(error.message, contains('Boom'));
    });

    test('tolerates a missing message and non-map details', () {
      final EngineError error = EngineError.fromPlatformException(
        PlatformException(code: 'busy', details: 'not a map'),
      );

      expect(error.code, EngineErrorCode.busy);
      expect(error.message, isNotEmpty);
      expect(error.details, isNull);
    });
  });
}
