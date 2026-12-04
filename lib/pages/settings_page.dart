import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants.dart';
import '../core/l10n_ext.dart';
import '../providers/settings_provider.dart';
import '../widgets/animated_in.dart';
import '../widgets/help_dialog.dart';
import '../widgets/language_selector.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final s = ref.watch(settingsProvider);
    final n = ref.read(settingsProvider.notifier);
    final sound = ref.read(appSoundServiceProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isPt = s.languageCode == 'pt';

    return Scaffold(
      appBar: AppBar(
        title: Text(l.settings),
        actions: const [HelpButton(), SizedBox(width: 4)],
      ),
      body: SafeArea(
        child: CenteredBody(
          maxWidth: 640,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              AnimatedIn(
                child: _Section(
                  title: isPt ? 'Áudio' : 'Audio',
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(
                      s.soundEnabled
                          ? Icons.volume_up_rounded
                          : Icons.volume_off_rounded,
                    ),
                    title: Text(
                      isPt
                          ? 'Som e música de fundo'
                          : 'Sound & background music',
                    ),
                    subtitle: Text(
                      isPt
                          ? 'Música ambiente em loop e efeitos sonoros de navegação'
                          : 'Looping ambient music and UI sound effects',
                    ),
                    value: s.soundEnabled,
                    onChanged: (enabled) {
                      n.setSoundEnabled(enabled);
                      if (enabled) {
                        sound.playToggle(enabled: true);
                      }
                    },
                  ),
                ),
              ),
              AnimatedIn(
                index: 1,
                child: _Section(
                  title: l.language,
                  child: const LanguageSelector(),
                ),
              ),
              AnimatedIn(
                index: 2,
                child: _Section(
                  title: l.theme,
                  child: SegmentedButton<ThemeMode>(
                    segments: [
                      ButtonSegment(
                        value: ThemeMode.system,
                        icon: const Icon(Icons.brightness_auto),
                        label: Text(l.themeSystem),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        icon: const Icon(Icons.light_mode),
                        label: Text(l.themeLight),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        icon: const Icon(Icons.dark_mode),
                        label: Text(l.themeDark),
                      ),
                    ],
                    selected: {s.themeMode},
                    onSelectionChanged: (v) {
                      sound.playSelection(enabled: s.soundEnabled);
                      n.setThemeMode(v.first);
                    },
                  ),
                ),
              ),
              AnimatedIn(
                index: 3,
                child: _Section(
                  title: l.seedColor,
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final c in kSeedColors)
                        InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () {
                            sound.playSelection(enabled: s.soundEnabled);
                            n.setSeedColor(c);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: c,
                              shape: BoxShape.circle,
                              border: s.seedColor == c.toARGB32()
                                  ? Border.all(
                                      color: scheme.onSurface,
                                      width: 3,
                                    )
                                  : null,
                            ),
                            child: s.seedColor == c.toARGB32()
                                ? const Icon(Icons.check, color: Colors.white)
                                : null,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              AnimatedIn(
                index: 4,
                child: _Section(
                  title: l.fontSize,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Text('A', style: TextStyle(fontSize: 14)),
                          Expanded(
                            child: Slider(
                              value: s.textScale,
                              min: 0.85,
                              max: 1.6,
                              divisions: 15,
                              label: '${(s.textScale * 100).round()}%',
                              onChanged: n.setTextScale,
                            ),
                          ),
                          const Text('A', style: TextStyle(fontSize: 28)),
                        ],
                      ),
                      Text('Aa Bb Cc 123', style: theme.textTheme.titleLarge),
                    ],
                  ),
                ),
              ),
              AnimatedIn(
                index: 5,
                child: _Section(
                  title: l.fontFamily,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final f in kFontFamilies)
                        ChoiceChip(
                          label: Text(
                            f.isEmpty ? l.fontDefault : f,
                            style: fontPreviewStyle(f),
                          ),
                          selected: s.fontFamily == f,
                          onSelected: (_) {
                            sound.playSelection(enabled: s.soundEnabled);
                            n.setFontFamily(f);
                          },
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 4),
              OutlinedButton.icon(
                icon: const Icon(Icons.restart_alt),
                label: Text(l.resetDefaults),
                onPressed: () {
                  sound.playControl(enabled: s.soundEnabled);
                  n.resetAppearance();
                },
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            Align(alignment: AlignmentDirectional.centerStart, child: child),
          ],
        ),
      ),
    );
  }
}
