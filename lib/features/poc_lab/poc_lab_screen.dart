import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/engine/composition_spec.dart';
import '../../core/engine/engine_client.dart';
import '../../core/engine/engine_error.dart';
import '../../core/engine/engine_event.dart';
import '../../core/engine/engine_info.dart';
import '../../core/engine/media_info.dart';
import 'export_lab_controller.dart';
import 'preview_lab_controller.dart';

/// Internal P0 test screen. Replaced in P1, strings are not localized.
class PocLabScreen extends StatefulWidget {
  const PocLabScreen({super.key, required this.engineClient});

  final EngineClient engineClient;

  @override
  State<PocLabScreen> createState() => _PocLabScreenState();
}

class _PocLabScreenState extends State<PocLabScreen> {
  late final Future<EngineInfo> _engineInfo = widget.engineClient
      .getEngineInfo();
  late final PreviewLabController _preview = PreviewLabController(
    widget.engineClient,
  );
  late final ExportLabController _export = ExportLabController(
    widget.engineClient,
  );
  MediaInfo? _first;
  MediaInfo? _second;
  CompositionSpec? _lastComposition;

  @override
  void dispose() {
    _preview.dispose();
    _export.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final MediaInfo? first = _first;
    final CompositionSpec? lastComposition = _lastComposition;
    return Scaffold(
      appBar: AppBar(title: const Text('Fupi P0 lab')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          _EngineInfoCard(engineInfo: _engineInfo),
          _VideoPickerCard(
            label: 'Pick video 1',
            engineClient: widget.engineClient,
            onPicked: (MediaInfo picked) => setState(() => _first = picked),
          ),
          _VideoPickerCard(
            label: 'Pick video 2 (optional)',
            engineClient: widget.engineClient,
            onPicked: (MediaInfo picked) => setState(() => _second = picked),
          ),
          if (first != null)
            _PreviewCard(
              first: first,
              second: _second,
              controller: _preview,
              onOpened: (CompositionSpec composition) =>
                  setState(() => _lastComposition = composition),
            ),
          if (first != null && lastComposition != null)
            _ExportCard(
              composition: lastComposition,
              width: first.width,
              height: first.height,
              controller: _export,
            ),
        ],
      ),
    );
  }
}

String _describeError(Object error) => error is EngineError
    ? 'Engine error ${error.code.wireValue}: ${error.message}'
    : 'Unexpected error: $error';

class _EngineInfoCard extends StatelessWidget {
  const _EngineInfoCard({required this.engineInfo});

  final Future<EngineInfo> engineInfo;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: FutureBuilder<EngineInfo>(
          future: engineInfo,
          builder: (BuildContext context, AsyncSnapshot<EngineInfo> snapshot) {
            if (snapshot.hasError) {
              return Text(_describeError(snapshot.error!));
            }
            final EngineInfo? info = snapshot.data;
            if (info == null) {
              return const Text('Contacting engine...');
            }
            return Text(
              'Contract v${info.contractVersion}\n'
              '${info.platform} ${info.osVersion}\n'
              '${info.mediaFramework} ${info.mediaFrameworkVersion}',
            );
          },
        ),
      ),
    );
  }
}

class _VideoPickerCard extends StatefulWidget {
  const _VideoPickerCard({
    required this.label,
    required this.engineClient,
    required this.onPicked,
  });

  final String label;
  final EngineClient engineClient;
  final ValueChanged<MediaInfo> onPicked;

  @override
  State<_VideoPickerCard> createState() => _VideoPickerCardState();
}

class _VideoPickerCardState extends State<_VideoPickerCard> {
  bool _isPicking = false;
  String _status = 'No video selected';

  Future<void> _pickVideo() async {
    setState(() => _isPicking = true);
    String status;
    MediaInfo? media;
    try {
      media = await widget.engineClient.pickVideo();
      status = media == null
          ? 'Selection cancelled'
          : '${media.displayName ?? '(no name)'}\n'
                '${media.width}x${media.height}, ${media.durationMs} ms\n'
                '${media.uri}';
    } on EngineError catch (error) {
      status = _describeError(error);
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _isPicking = false;
      _status = status;
    });
    if (media != null) {
      widget.onPicked(media);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            FilledButton(
              onPressed: _isPicking ? null : _pickVideo,
              child: Text(widget.label),
            ),
            const SizedBox(height: 12),
            Text(_status),
          ],
        ),
      ),
    );
  }
}

/// Trimmed clip starting at a quarter of [media], ending at three quarters or
/// after [maxLengthMs], whichever comes first.
ClipSpec _clipFrom(MediaInfo media, {int? maxLengthMs}) {
  final int startMs = media.durationMs ~/ 4;
  final int endMs = media.durationMs * 3 ~/ 4;
  return ClipSpec.trimmed(
    media,
    startMs: startMs,
    endMs: maxLengthMs == null ? endMs : math.min(endMs, startMs + maxLengthMs),
  );
}

/// Previews either one trimmed clip of [first], or a trimmed clip of [first]
/// followed by one of [second] (or of [first] again when absent).
///
/// The output size is the displayed size of [first].
class _PreviewCard extends StatefulWidget {
  const _PreviewCard({
    required this.first,
    required this.second,
    required this.controller,
    required this.onOpened,
  });

  final MediaInfo first;
  final MediaInfo? second;
  final PreviewLabController controller;

  /// Called with each composition sent to the preview.
  final ValueChanged<CompositionSpec> onOpened;

  @override
  State<_PreviewCard> createState() => _PreviewCardState();
}

class _PreviewCardState extends State<_PreviewCard> {
  static const int _twoClipsLengthMs = 3000;

  /// Slider position while the user drags it, before seeking.
  double? _dragPositionMs;

  /// Description of the last composition opened.
  String? _description;

  Future<void> _open(List<ClipSpec> clips) {
    final CompositionSpec composition = CompositionSpec(clips);
    setState(() {
      _description =
          '${clips.map((ClipSpec c) => '${c.startMs}-${c.endMs} ms').join(' + ')}'
          ' = ${composition.durationMs} ms';
    });
    widget.onOpened(composition);
    return widget.controller.open(
      composition,
      width: widget.first.width,
      height: widget.first.height,
    );
  }

  Future<void> _openOneClip() => _open(<ClipSpec>[_clipFrom(widget.first)]);

  Future<void> _openTwoClips() => _open(<ClipSpec>[
    _clipFrom(widget.first, maxLengthMs: _twoClipsLengthMs),
    _clipFrom(widget.second ?? widget.first, maxLengthMs: _twoClipsLengthMs),
  ]);

  /// Both whole videos, long enough to cancel their export by hand.
  Future<void> _openFullVideos() => _open(<ClipSpec>[
    for (final MediaInfo media in <MediaInfo>[
      widget.first,
      widget.second ?? widget.first,
    ])
      ClipSpec.trimmed(media, startMs: 0, endMs: media.durationMs),
  ]);

  @override
  Widget build(BuildContext context) {
    final String? description = _description;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ListenableBuilder(
          listenable: widget.controller,
          builder: (BuildContext context, Widget? child) {
            final PreviewLabController preview = widget.controller;
            final int? textureId = preview.textureId;
            final double? aspectRatio = preview.aspectRatio;
            final int durationMs = preview.durationMs ?? 0;
            final EngineError? error = preview.error;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  spacing: 8,
                  children: <Widget>[
                    FilledButton(
                      onPressed: preview.isOpening ? null : _openOneClip,
                      child: const Text('Preview 1 clip'),
                    ),
                    FilledButton(
                      onPressed: preview.isOpening ? null : _openTwoClips,
                      child: const Text('Preview 2 clips'),
                    ),
                    FilledButton(
                      onPressed: preview.isOpening ? null : _openFullVideos,
                      child: const Text('Preview full videos'),
                    ),
                  ],
                ),
                if (description != null) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(description),
                ],
                if (textureId != null && aspectRatio != null) ...<Widget>[
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 360,
                    child: Center(
                      child: AspectRatio(
                        aspectRatio: aspectRatio,
                        // Black like the padding bars of the exported file.
                        child: ColoredBox(
                          color: Colors.black,
                          child: Texture(textureId: textureId),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: <Widget>[
                      IconButton(
                        onPressed: preview.togglePlay,
                        icon: Icon(
                          preview.isPlaying ? Icons.pause : Icons.play_arrow,
                        ),
                      ),
                      Expanded(
                        child: Slider(
                          max: durationMs > 0 ? durationMs.toDouble() : 1,
                          value:
                              (_dragPositionMs ?? preview.positionMs.toDouble())
                                  .clamp(
                                    0,
                                    durationMs > 0 ? durationMs.toDouble() : 1,
                                  ),
                          onChanged: durationMs > 0
                              ? (double value) =>
                                    setState(() => _dragPositionMs = value)
                              : null,
                          onChangeEnd: (double value) {
                            setState(() => _dragPositionMs = null);
                            preview.seekTo(value.round());
                          },
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '${preview.state.name}, '
                    '${preview.positionMs} / ${preview.durationMs ?? '?'} ms',
                  ),
                ],
                if (error != null) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(_describeError(error)),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Exports the composition last sent to the preview, at the same size.
class _ExportCard extends StatelessWidget {
  const _ExportCard({
    required this.composition,
    required this.width,
    required this.height,
    required this.controller,
  });

  final CompositionSpec composition;
  final int width;
  final int height;
  final ExportLabController controller;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ListenableBuilder(
          listenable: controller,
          builder: (BuildContext context, Widget? child) {
            final int? percent = controller.percent;
            final ExportCompletedEvent? result = controller.result;
            final EngineError? error = controller.error;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                FilledButton(
                  onPressed: controller.isRunning
                      ? null
                      : () => controller.start(
                          composition,
                          width: width,
                          height: height,
                        ),
                  child: const Text('Export last preview'),
                ),
                if (controller.isRunning) ...<Widget>[
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: percent == null ? null : percent / 100,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    percent == null ? 'Exporting...' : 'Exporting $percent%',
                  ),
                  TextButton(
                    onPressed: controller.cancel,
                    child: const Text('Cancel'),
                  ),
                ],
                if (controller.wasCancelled) ...<Widget>[
                  const SizedBox(height: 8),
                  const Text('Export cancelled'),
                ],
                if (result != null) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    'Exported ${result.durationMs} ms, '
                    '${result.sizeBytes} bytes\n${result.path}',
                  ),
                ],
                if (error != null) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(_describeError(error)),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
