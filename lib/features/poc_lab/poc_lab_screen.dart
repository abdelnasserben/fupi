import 'package:material_ui/material_ui.dart';

import '../../core/engine/engine_client.dart';
import '../../core/engine/engine_error.dart';
import '../../core/engine/engine_info.dart';
import '../../core/engine/media_info.dart';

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Fupi P0 lab')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          _EngineInfoCard(engineInfo: _engineInfo),
          _VideoPickerCard(engineClient: widget.engineClient),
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
  const _VideoPickerCard({required this.engineClient});

  final EngineClient engineClient;

  @override
  State<_VideoPickerCard> createState() => _VideoPickerCardState();
}

class _VideoPickerCardState extends State<_VideoPickerCard> {
  bool _isPicking = false;
  String _status = 'No video selected';

  Future<void> _pickVideo() async {
    setState(() => _isPicking = true);
    String status;
    try {
      final MediaInfo? media = await widget.engineClient.pickVideo();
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
