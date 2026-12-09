import 'package:material_ui/material_ui.dart';

import '../../core/engine/composition_spec.dart';
import '../../core/engine/engine_client.dart';
import '../../core/engine/engine_error.dart';
import '../../core/engine/engine_info.dart';
import '../../core/engine/media_info.dart';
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
  MediaInfo? _media;

  @override
  void dispose() {
    _preview.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final MediaInfo? media = _media;
    return Scaffold(
      appBar: AppBar(title: const Text('Fupi P0 lab')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          _EngineInfoCard(engineInfo: _engineInfo),
          _VideoPickerCard(
            engineClient: widget.engineClient,
            onPicked: (MediaInfo picked) => setState(() => _media = picked),
          ),
          if (media != null) _PreviewCard(media: media, controller: _preview),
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
  const _VideoPickerCard({required this.engineClient, required this.onPicked});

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
              child: const Text('Pick video'),
            ),
            const SizedBox(height: 12),
            Text(_status),
          ],
        ),
      ),
    );
  }
}

/// Previews the middle half of the picked video, a single trimmed clip.
class _PreviewCard extends StatefulWidget {
  const _PreviewCard({required this.media, required this.controller});

  final MediaInfo media;
  final PreviewLabController controller;

  @override
  State<_PreviewCard> createState() => _PreviewCardState();
}

class _PreviewCardState extends State<_PreviewCard> {
  /// Slider position while the user drags it, before seeking.
  double? _dragPositionMs;

  ClipSpec get _clip => ClipSpec.trimmed(
    widget.media,
    startMs: widget.media.durationMs ~/ 4,
    endMs: widget.media.durationMs * 3 ~/ 4,
  );

  Future<void> _open() => widget.controller.open(
    CompositionSpec(<ClipSpec>[_clip]),
    width: widget.media.width,
    height: widget.media.height,
  );

  @override
  Widget build(BuildContext context) {
    final ClipSpec clip = _clip;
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
                FilledButton(
                  onPressed: preview.isOpening ? null : _open,
                  child: const Text('Preview middle half'),
                ),
                const SizedBox(height: 8),
                Text('Clip ${clip.startMs}-${clip.endMs} ms of the source'),
                if (textureId != null && aspectRatio != null) ...<Widget>[
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 360,
                    child: Center(
                      child: AspectRatio(
                        aspectRatio: aspectRatio,
                        child: Texture(textureId: textureId),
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
