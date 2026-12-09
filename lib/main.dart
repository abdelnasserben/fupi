import 'package:material_ui/material_ui.dart';

import 'app/fupi_app.dart';
import 'core/engine/engine_client.dart';

void main() {
  runApp(FupiApp(engineClient: EngineClient()));
}
