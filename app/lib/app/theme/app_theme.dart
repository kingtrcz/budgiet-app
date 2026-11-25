import 'package:material_ui/material_ui.dart';

abstract final class AppTheme {
  static final light = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF477A59)),
    scaffoldBackgroundColor: const Color(0xFFF7F8F4),
  );
}
