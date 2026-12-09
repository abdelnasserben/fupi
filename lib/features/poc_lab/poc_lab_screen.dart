import 'package:material_ui/material_ui.dart';

import '../../core/engine/engine_client.dart';
import '../../core/engine/engine_error.dart';
import '../../core/engine/engine_info.dart';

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
        children: <Widget>[_EngineInfoCard(engineInfo: _engineInfo)],
      ),
    );
  }
}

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
              final Object error = snapshot.error!;
              return Text(
                error is EngineError
                    ? 'Engine error ${error.code.wireValue}: ${error.message}'
                    : 'Unexpected error: $error',
              );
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
