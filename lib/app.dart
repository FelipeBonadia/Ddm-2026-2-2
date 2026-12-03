import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/l10n_ext.dart';
import 'core/languages.dart';
import 'core/localization/fallback_delegates.dart';
import 'core/router.dart';
import 'core/theme.dart';
import 'providers/settings_provider.dart';

class ReadFlowApp extends ConsumerWidget {
  const ReadFlowApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final router = ref.watch(routerProvider);

    // Sincroniza o estado inicial do som e reage a mudanças em qualquer página.
    ref
        .read(appSoundServiceProvider)
        .setSoundEnabled(ref.read(soundEnabledProvider));
    ref.listen(soundEnabledProvider, (_, enabled) {
      ref.read(appSoundServiceProvider).setSoundEnabled(enabled);
    });

    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(s, Brightness.light),
      darkTheme: buildTheme(s, Brightness.dark),
      themeMode: s.themeMode,
      locale: Locale(s.languageCode),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...fallbackLocalizationDelegates,
      ],
      routerConfig: router,
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(textScaler: TextScaler.linear(s.textScale)),
          child: Directionality(
            textDirection: kRtlLanguages.contains(s.languageCode)
                ? TextDirection.rtl
                : TextDirection.ltr,
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
    );
  }
}
