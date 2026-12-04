import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/languages.dart';
import '../services/sound_service.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) =>
      throw UnimplementedError('sharedPreferencesProvider não inicializado'),
);

@immutable
class AppSettings {
  const AppSettings({
    required this.themeMode,
    required this.textScale,
    required this.fontFamily,
    required this.seedColor,
    required this.languageCode,
    required this.soundEnabled,
  });

  final ThemeMode themeMode;
  final double textScale;
  final String fontFamily;
  final int seedColor;
  final String languageCode;
  final bool soundEnabled;

  AppSettings copyWith({
    ThemeMode? themeMode,
    double? textScale,
    String? fontFamily,
    int? seedColor,
    String? languageCode,
    bool? soundEnabled,
  }) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    textScale: textScale ?? this.textScale,
    fontFamily: fontFamily ?? this.fontFamily,
    seedColor: seedColor ?? this.seedColor,
    languageCode: languageCode ?? this.languageCode,
    soundEnabled: soundEnabled ?? this.soundEnabled,
  );
}

class SettingsNotifier extends Notifier<AppSettings> {
  late SharedPreferences _prefs;

  static const _kTheme = 'theme_mode';
  static const _kScale = 'text_scale';
  static const _kFont = 'font_family';
  static const _kSeed = 'seed_color';
  static const _kLang = 'language';
  static const _kSound = 'sound_enabled';

  @override
  AppSettings build() {
    _prefs = ref.watch(sharedPreferencesProvider);
    final device = WidgetsBinding.instance.platformDispatcher.locale;
    final deviceLang = kLanguages.any((l) => l.code == device.languageCode)
        ? device.languageCode
        : 'en';
    return AppSettings(
      themeMode: ThemeMode.values.firstWhere(
        (m) => m.name == _prefs.getString(_kTheme),
        orElse: () => ThemeMode.system,
      ),
      textScale: _prefs.getDouble(_kScale) ?? 1.0,
      fontFamily: _prefs.getString(_kFont) ?? '',
      seedColor: _prefs.getInt(_kSeed) ?? const Color(0xFF795C43).toARGB32(),
      languageCode: _prefs.getString(_kLang) ?? deviceLang,
      soundEnabled: _prefs.getBool(_kSound) ?? false,
    );
  }

  void setThemeMode(ThemeMode m) {
    state = state.copyWith(themeMode: m);
    _prefs.setString(_kTheme, m.name);
  }

  void setTextScale(double v) {
    state = state.copyWith(textScale: v);
    _prefs.setDouble(_kScale, v);
  }

  void setFontFamily(String f) {
    state = state.copyWith(fontFamily: f);
    _prefs.setString(_kFont, f);
  }

  void setSeedColor(Color c) {
    final v = c.toARGB32();
    state = state.copyWith(seedColor: v);
    _prefs.setInt(_kSeed, v);
  }

  void setLanguage(String code) {
    state = state.copyWith(languageCode: code);
    _prefs.setString(_kLang, code);
  }

  void setSoundEnabled(bool enabled) {
    state = state.copyWith(soundEnabled: enabled);
    _prefs.setBool(_kSound, enabled);
  }

  /// Volta tema, fonte, tamanho e cor ao padrão (mantém idioma, som e moeda).
  void resetAppearance() {
    state = state.copyWith(
      themeMode: ThemeMode.system,
      textScale: 1.0,
      fontFamily: '',
      seedColor: const Color(0xFF795C43).toARGB32(),
    );
    _prefs.remove(_kTheme);
    _prefs.remove(_kScale);
    _prefs.remove(_kFont);
    _prefs.remove(_kSeed);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

final soundEnabledProvider = Provider<bool>(
  (ref) => ref.watch(settingsProvider.select((s) => s.soundEnabled)),
);

final appSoundServiceProvider = Provider<AppSoundService>((ref) {
  final service = AppSoundService();
  ref.onDispose(() => unawaited(service.dispose()));
  return service;
});
