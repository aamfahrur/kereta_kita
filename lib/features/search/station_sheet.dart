import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../domain/schedule.dart';
import '../../providers.dart';
import '../../widgets/common.dart';

Future<void> pickStation(
  BuildContext context, {
  required String title,
  required String selected,
  required ValueChanged<String> onPicked,
}) async {
  final code = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _StationSheet(title: title, selected: selected),
  );
  if (code != null) onPicked(code);
}

class _StationSheet extends ConsumerStatefulWidget {
  const _StationSheet({required this.title, required this.selected});

  final String title;
  final String selected;

  @override
  ConsumerState<_StationSheet> createState() => _StationSheetState();
}

class _StationSheetState extends ConsumerState<_StationSheet> {
  String _search = '';

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: FractionallySizedBox(
      heightFactor: .85,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(widget.title, style: context.text.titleLarge),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              onChanged: (value) => setState(() => _search = value),
              decoration: const InputDecoration(
                hintText: 'Cari kota, stasiun, atau kode',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          Expanded(
            child: switch (ref.watch(stationsProvider)) {
              AsyncData(:final value) => _list(value),
              AsyncError(:final error, isLoading: false) => StateMessage.error(
                error,
                onRetry: () => ref.invalidate(stationsProvider),
              ),
              _ => const LoadingBlocks(
                label: 'Memuat stasiun',
                height: 56,
                count: 6,
              ),
            },
          ),
        ],
      ),
    ),
  );

  Widget _list(List<Station> stations) {
    final needle = _search.trim().toLowerCase();
    final found = [
      for (final s in stations)
        if ('${s.city} ${s.name} ${s.code}'.toLowerCase().contains(needle)) s,
    ];
    if (found.isEmpty) {
      return const StateMessage(
        icon: Icons.location_off_outlined,
        title: 'Stasiun tidak ditemukan',
        message: 'Coba nama kota lain, misalnya Semarang.',
      );
    }
    return ListView.builder(
      itemCount: found.length,
      itemBuilder: (context, i) {
        final s = found[i];
        return ListTile(
          selected: s.code == widget.selected,
          selectedTileColor: context.colors.surfaceContainerHighest,
          onTap: () => Navigator.pop(context, s.code),
          leading: SizedBox(
            width: 56,
            child: Text(
              s.code,
              style: board(22, color: context.colors.primary),
            ),
          ),
          title: Text(
            s.name,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(s.city),
          trailing: s.code == widget.selected ? const Icon(Icons.check) : null,
        );
      },
    );
  }
}
