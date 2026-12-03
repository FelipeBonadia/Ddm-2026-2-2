import 'package:flutter/widgets.dart';

class AppLanguage {
  const AppLanguage(this.code, this.nativeName, this.country);

  /// Código do idioma (igual ao sufixo do arquivo .arb).
  final String code;
  final String nativeName;

  /// País cuja bandeira representa o idioma.
  final String country;

  Locale get locale => Locale(code);

  /// Bandeira como emoji (letras indicadoras regionais).
  String get flag => String.fromCharCodes(
    country.toUpperCase().codeUnits.map((c) => 0x1F1E6 + c - 0x41),
  );
}

const List<AppLanguage> kLanguages = [
  AppLanguage('ar', 'العربية', 'SA'),
  AppLanguage('bn', 'বাংলা', 'BD'),
  AppLanguage('zh', '中文', 'CN'),
  AppLanguage('de', 'Deutsch', 'DE'),
  AppLanguage('en', 'English', 'US'),
  AppLanguage('fil', 'Filipino', 'PH'),
  AppLanguage('fr', 'Français', 'FR'),
  AppLanguage('hi', 'हिन्दी', 'IN'),
  AppLanguage('id', 'Bahasa Indonesia', 'ID'),
  AppLanguage('it', 'Italiano', 'IT'),
  AppLanguage('jv', 'Basa Jawa', 'ID'),
  AppLanguage('ja', '日本語', 'JP'),
  AppLanguage('ko', '한국어', 'KR'),
  AppLanguage('ml', 'മലയാളം', 'IN'),
  AppLanguage('pa', 'پنجابی', 'PK'),
  AppLanguage('pl', 'Polski', 'PL'),
  AppLanguage('pt', 'Português', 'BR'),
  AppLanguage('ru', 'Русский', 'RU'),
  AppLanguage('es', 'Español', 'ES'),
  AppLanguage('ta', 'தமிழ்', 'IN'),
  AppLanguage('tr', 'Türkçe', 'TR'),
  AppLanguage('ur', 'اردو', 'PK'),
  AppLanguage('vi', 'Tiếng Việt', 'VN'),
];

const Set<String> kRtlLanguages = {'ar', 'ur', 'pa'};

AppLanguage languageByCode(String code) =>
    kLanguages.firstWhere((l) => l.code == code, orElse: () => kLanguages[4]);
