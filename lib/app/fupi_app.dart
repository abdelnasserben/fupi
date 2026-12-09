import 'package:material_ui/material_ui.dart';

import '../core/engine/engine_client.dart';
import '../features/poc_lab/poc_lab_screen.dart';

class FupiApp extends StatelessWidget {
  const FupiApp({super.key, required this.engineClient});

  final EngineClient engineClient;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fupi',
      theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.deepPurple)),
      home: PocLabScreen(engineClient: engineClient),
    );
  }
}
