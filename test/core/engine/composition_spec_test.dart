import 'package:flutter_test/flutter_test.dart';
import 'package:fupi/core/engine/composition_spec.dart';
import 'package:fupi/core/engine/media_info.dart';

void main() {
  const MediaInfo first = MediaInfo(
    uri: 'content://media/video/1',
    durationMs: 15000,
    width: 1080,
    height: 1920,
  );
  const MediaInfo second = MediaInfo(
    uri: 'content://media/video/2',
    durationMs: 8000,
    width: 1920,
    height: 1080,
  );

  group('ClipSpec.trimmed', () {
    test('keeps the media URI and full duration', () {
      final ClipSpec clip = ClipSpec.trimmed(first, startMs: 1000, endMs: 4000);

      expect(clip.uri, first.uri);
      expect(clip.mediaDurationMs, 15000);
      expect(clip.durationMs, 3000);
    });

    test('accepts a clip covering the whole media', () {
      final ClipSpec clip = ClipSpec.trimmed(first, startMs: 0, endMs: 15000);

      expect(clip.durationMs, 15000);
    });

    test('rejects bounds the engine would refuse', () {
      expect(
        () => ClipSpec.trimmed(first, startMs: -1, endMs: 4000),
        throwsArgumentError,
      );
      expect(
        () => ClipSpec.trimmed(first, startMs: 4000, endMs: 4000),
        throwsArgumentError,
      );
      expect(
        () => ClipSpec.trimmed(first, startMs: 0, endMs: 15001),
        throwsArgumentError,
      );
    });
  });

  group('CompositionSpec', () {
    test('serializes clips in order with every contract field', () {
      final CompositionSpec spec = CompositionSpec(<ClipSpec>[
        ClipSpec.trimmed(first, startMs: 1000, endMs: 4000),
        ClipSpec.trimmed(second, startMs: 0, endMs: 2500),
      ]);

      expect(spec.durationMs, 5500);
      expect(spec.toMap(), <String, Object?>{
        'clips': <Map<String, Object?>>[
          <String, Object?>{
            'uri': 'content://media/video/1',
            'mediaDurationMs': 15000,
            'startMs': 1000,
            'endMs': 4000,
          },
          <String, Object?>{
            'uri': 'content://media/video/2',
            'mediaDurationMs': 8000,
            'startMs': 0,
            'endMs': 2500,
          },
        ],
      });
    });

    test('rejects an empty list', () {
      expect(() => CompositionSpec(<ClipSpec>[]), throwsArgumentError);
    });

    test('is not affected by later changes to the source list', () {
      final List<ClipSpec> clips = <ClipSpec>[
        ClipSpec.trimmed(first, startMs: 0, endMs: 1000),
      ];
      final CompositionSpec spec = CompositionSpec(clips);

      clips.add(ClipSpec.trimmed(second, startMs: 0, endMs: 1000));

      expect(spec.clips, hasLength(1));
    });
  });
}
