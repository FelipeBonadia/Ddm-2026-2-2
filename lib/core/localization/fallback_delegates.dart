import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// O Flutter não traz textos internos (calendário, "OK", "Cancelar"...) para
/// alguns idiomas, como o javanês (jv). Estes delegates usam o indonésio
/// como reserva nesses casos, para o app não quebrar.
const Locale _fallback = Locale('id');

class _MaterialFallbackDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  const _MaterialFallbackDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<MaterialLocalizations> load(Locale locale) {
    final l = GlobalMaterialLocalizations.delegate.isSupported(locale)
        ? locale
        : _fallback;
    return GlobalMaterialLocalizations.delegate.load(l);
  }

  @override
  bool shouldReload(
    covariant LocalizationsDelegate<MaterialLocalizations> old,
  ) => false;
}

class _CupertinoFallbackDelegate
    extends LocalizationsDelegate<CupertinoLocalizations> {
  const _CupertinoFallbackDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<CupertinoLocalizations> load(Locale locale) {
    final l = GlobalCupertinoLocalizations.delegate.isSupported(locale)
        ? locale
        : _fallback;
    return GlobalCupertinoLocalizations.delegate.load(l);
  }

  @override
  bool shouldReload(
    covariant LocalizationsDelegate<CupertinoLocalizations> old,
  ) => false;
}

const List<LocalizationsDelegate<dynamic>> fallbackLocalizationDelegates = [
  _MaterialFallbackDelegate(),
  _CupertinoFallbackDelegate(),
  GlobalWidgetsLocalizations.delegate,
];
