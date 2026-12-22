import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../data/simulated_network.dart';
import '../../providers.dart';
import '../../widgets/common.dart';

Future<void> showSettings(BuildContext context) => showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => const _SettingsSheet(),
);

class _SettingsSheet extends ConsumerWidget {
  const _SettingsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(themeModeProvider);
    final network = ref.watch(networkModeProvider);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Tampilan', style: context.text.titleLarge),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (mode, label) in const [
                (ThemeMode.system, 'Ikuti sistem'),
                (ThemeMode.light, 'Terang'),
                (ThemeMode.dark, 'Gelap'),
              ])
                ChoicePill(
                  label: label,
                  selected: theme == mode,
                  onTap: () => ref.read(themeModeProvider.notifier).set(mode),
                ),
            ],
          ),
          const SizedBox(height: 24),
          Text('Simulasi jaringan', style: context.text.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Aplikasi ini tidak memakai server. Pilih kondisi yang ingin dilihat.',
            style: context.text.bodySmall,
          ),
          const SizedBox(height: 10),
          for (final mode in NetworkMode.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ChoiceTile(
                title: mode.label,
                subtitle: mode.description,
                selected: network == mode,
                onTap: () => ref.read(networkModeProvider.notifier).set(mode),
              ),
            ),
        ],
      ),
    );
  }
}
