import 'package:material_ui/material_ui.dart';
import 'package:nova_toll/app.dart';
import 'package:timezone/data/latest.dart' as tzdata;

export 'package:nova_toll/app.dart' show NovaTollApp;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  runApp(const NovaTollApp());
}
