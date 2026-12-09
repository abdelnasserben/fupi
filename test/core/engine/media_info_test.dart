import 'package:flutter_test/flutter_test.dart';
import 'package:fupi/core/engine/engine_error.dart';
import 'package:fupi/core/engine/media_info.dart';

void main() {
  Map<Object?, Object?> validMap() => <Object?, Object?>{
    'uri': 'content://media/video/1',
    'durationMs': 12000,
    'width': 1080,
    'height': 1920,
    'displayName': 'clip.mp4',
  };

  test('parses every field', () {
    final MediaInfo media = MediaInfo.fromMap(validMap());

    expect(media.uri, 'content://media/video/1');
    expect(media.durationMs, 12000);
    expect(media.width, 1080);
    expect(media.height, 1920);
    expect(media.displayName, 'clip.mp4');
  });

  test('accepts a null display name', () {
    final MediaInfo media = MediaInfo.fromMap(
      validMap()..['displayName'] = null,
    );

    expect(media.displayName, isNull);
  });

  test('rejects a missing or mistyped field', () {
    for (final String key in <String>['uri', 'durationMs', 'width', 'height']) {
      expect(
        () => MediaInfo.fromMap(validMap()..remove(key)),
        throwsA(isA<EngineError>()),
        reason: 'missing $key',
      );
    }
    expect(
      () => MediaInfo.fromMap(validMap()..['durationMs'] = '12000'),
      throwsA(isA<EngineError>()),
    );
  });
}
