import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/languages.dart';
import '../providers/settings_provider.dart';

/// Bandeirinhas para escolher o idioma.
class LanguageSelector extends ConsumerWidget {
  const LanguageSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(settingsProvider).languageCode;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final lang in kLanguages)
              Tooltip(
                message: lang.nativeName,
                child: Semantics(
                  button: true,
                  selected: lang.code == current,
                  label: lang.nativeName,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => ref
                        .read(settingsProvider.notifier)
                        .setLanguage(lang.code),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: lang.code == current
                            ? scheme.primaryContainer
                            : Colors.transparent,
                        border: Border.all(
                          color: lang.code == current
                              ? scheme.primary
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: Text(
                        lang.flag,
                        style: const TextStyle(
                          fontSize: 28,
                          fontFamilyFallback: ['Noto Color Emoji'],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: Text(
            languageByCode(current).nativeName,
            key: ValueKey(current),
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
      ],
    );
  }
}
