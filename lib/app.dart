import 'package:material_ui/material_ui.dart';
import 'package:nova_toll/data/pricing.dart';
import 'package:nova_toll/screens/planner_page.dart';
import 'package:nova_toll/theme/app_theme.dart';

class NovaTollApp extends StatelessWidget {
  const NovaTollApp({
    super.key,
    this.service,
    this.themeMode = ThemeMode.system,
  });
  final PricingService? service;
  final ThemeMode themeMode;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Nova Toll',
    debugShowCheckedModeBanner: false,
    theme: novaTollTheme(Brightness.light),
    darkTheme: novaTollTheme(Brightness.dark),
    themeMode: themeMode,
    home: PlannerPage(service: service),
  );
}
