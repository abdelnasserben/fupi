import 'package:flutter_test/flutter_test.dart';
import 'package:fupi/core/engine/engine_error.dart';
import 'package:fupi/core/engine/engine_event.dart';

void main() {
  test('parses preview.state', () {
    final EngineEvent? event = EngineEvent.tryParse(<Object?, Object?>{
      'type': 'preview.state',
      'textureId': 7,
      'state': 'ready',
      'isPlaying': true,
      'durationMs': 7500,
    });

    expect(
      event,
      isA<PreviewStateEvent>()
          .having((PreviewStateEvent e) => e.textureId, 'textureId', 7)
          .having(
            (PreviewStateEvent e) => e.state,
            'state',
            PreviewPlaybackState.ready,
          )
          .having((PreviewStateEvent e) => e.isPlaying, 'isPlaying', true)
          .having((PreviewStateEvent e) => e.durationMs, 'durationMs', 7500),
    );
  });

  test('parses preview.state with an unknown duration', () {
    final EngineEvent? event = EngineEvent.tryParse(<Object?, Object?>{
      'type': 'preview.state',
      'textureId': 7,
      'state': 'idle',
      'isPlaying': false,
      'durationMs': null,
    });

    expect(
      event,
      isA<PreviewStateEvent>().having(
        (PreviewStateEvent e) => e.durationMs,
        'durationMs',
        isNull,
      ),
    );
  });

  test('parses preview.position', () {
    final EngineEvent? event = EngineEvent.tryParse(<Object?, Object?>{
      'type': 'preview.position',
      'textureId': 7,
      'positionMs': 1200,
    });

    expect(
      event,
      isA<PreviewPositionEvent>().having(
        (PreviewPositionEvent e) => e.positionMs,
        'positionMs',
        1200,
      ),
    );
  });

  test('parses preview.failed into an EngineError', () {
    final EngineEvent? event = EngineEvent.tryParse(<Object?, Object?>{
      'type': 'preview.failed',
      'textureId': 7,
      'code': 'unsupported_format',
      'message': 'Decoder',
      'details': <Object?, Object?>{'nativeErrorCode': 4003},
    });

    expect(event, isA<PreviewFailedEvent>());
    final EngineError error = (event! as PreviewFailedEvent).error;
    expect(error.code, EngineErrorCode.unsupportedFormat);
    expect(error.details, <String, Object?>{'nativeErrorCode': 4003});
  });

  test('parses export events', () {
    expect(
      EngineEvent.tryParse(<Object?, Object?>{
        'type': 'export.progress',
        'exportId': 'e1',
        'percent': null,
      }),
      isA<ExportProgressEvent>().having(
        (ExportProgressEvent e) => e.percent,
        'percent',
        isNull,
      ),
    );
    expect(
      EngineEvent.tryParse(<Object?, Object?>{
        'type': 'export.completed',
        'exportId': 'e1',
        'path': '/data/exports/e1.mp4',
        'sizeBytes': 1000,
        'durationMs': 6000,
      }),
      isA<ExportCompletedEvent>()
          .having((ExportCompletedEvent e) => e.exportId, 'exportId', 'e1')
          .having((ExportCompletedEvent e) => e.durationMs, 'durationMs', 6000),
    );
    expect(
      EngineEvent.tryParse(<Object?, Object?>{
        'type': 'export.cancelled',
        'exportId': 'e1',
      }),
      isA<ExportCancelledEvent>(),
    );
    expect(
      EngineEvent.tryParse(<Object?, Object?>{
        'type': 'export.failed',
        'exportId': 'e1',
        'code': 'export_failed',
        'message': 'Muxer',
      }),
      isA<ExportFailedEvent>().having(
        (ExportFailedEvent e) => e.error.code,
        'code',
        EngineErrorCode.exportFailed,
      ),
    );
  });

  test('returns null for unknown or malformed events', () {
    expect(EngineEvent.tryParse(null), isNull);
    expect(EngineEvent.tryParse('preview.state'), isNull);
    expect(
      EngineEvent.tryParse(<Object?, Object?>{'type': 'future.event'}),
      isNull,
    );
    expect(
      EngineEvent.tryParse(<Object?, Object?>{
        'type': 'preview.state',
        'textureId': 7,
        'state': 'paused',
        'isPlaying': false,
        'durationMs': null,
      }),
      isNull,
    );
    expect(
      EngineEvent.tryParse(<Object?, Object?>{
        'type': 'preview.position',
        'textureId': '7',
        'positionMs': 0,
      }),
      isNull,
    );
  });
}
