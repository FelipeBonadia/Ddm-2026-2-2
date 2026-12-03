import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../providers/settings_provider.dart';

ThemeData buildTheme(AppSettings s, Brightness brightness) {
  final generatedScheme = ColorScheme.fromSeed(
    seedColor: Color(s.seedColor),
    brightness: brightness,
  );
  final scheme = generatedScheme.copyWith(
    surface: brightness == Brightness.light
        ? const Color(0xFFFAF8F3)
        : const Color(0xFF191714),
    surfaceContainerLowest: brightness == Brightness.light
        ? const Color(0xFFFFFFFF)
        : const Color(0xFF211E1A),
  );
  final base = ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    cardTheme: const CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      border: OutlineInputBorder(),
    ),
  );
  var text = base.textTheme.copyWith(
    displayLarge: base.textTheme.displayLarge?.copyWith(fontFamily: 'serif'),
    displayMedium: base.textTheme.displayMedium?.copyWith(fontFamily: 'serif'),
    displaySmall: base.textTheme.displaySmall?.copyWith(fontFamily: 'serif'),
    headlineLarge: base.textTheme.headlineLarge?.copyWith(fontFamily: 'serif'),
    headlineMedium: base.textTheme.headlineMedium?.copyWith(
      fontFamily: 'serif',
    ),
    headlineSmall: base.textTheme.headlineSmall?.copyWith(fontFamily: 'serif'),
  );
  if (s.fontFamily.isNotEmpty) {
    try {
      text = GoogleFonts.getTextTheme(s.fontFamily, text);
    } catch (_) {
      // fonte inexistente: mantém a padrão
    }
  }
  return base.copyWith(textTheme: text);
}
