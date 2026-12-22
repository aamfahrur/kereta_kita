import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../domain/results_filter.dart';
import '../../domain/schedule.dart';
import '../../providers.dart';
import '../../widgets/common.dart';

Future<void> showFilterSheet(BuildContext context, List<Schedule> all) =>
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _FilterSheet(all),
    );

/// Edits a copy, so closing the sheet without applying changes nothing.
class _FilterSheet extends ConsumerStatefulWidget {
  const _FilterSheet(this.all);
  final List<Schedule> all;

  @override
  ConsumerState<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<_FilterSheet> {
  late final _initial = ref.read(resultsFilterProvider);
  late Set<String> _classes = {..._initial.classes};
  late Set<DayPart> _dayParts = {..._initial.dayParts};

  late final _prices = widget.all.map((s) => s.price).toList()..sort();
  late final _classNames = {for (final s in widget.all) s.trainClass};
  late int _maxPrice = (_initial.maxPrice ?? _prices.last).clamp(
    _prices.first,
    _prices.last,
  );

  ResultsFilter get _filter => ResultsFilter(
    sort: _initial.sort,
    classes: _classes,
    dayParts: _dayParts,
    maxPrice: _maxPrice >= _prices.last ? null : _maxPrice,
  );

  Set<T> _toggled<T>(Set<T> set, T value) =>
      set.contains(value) ? ({...set}..remove(value)) : {...set, value};

  @override
  Widget build(BuildContext context) {
    final count = _filter.apply(widget.all).length;
    final low = _prices.first, high = _prices.last;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Kelas', style: context.text.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final name in _classNames)
                  ChoicePill(
                    label: name,
                    selected: _classes.contains(name),
                    onTap: () =>
                        setState(() => _classes = _toggled(_classes, name)),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Text('Jam berangkat', style: context.text.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final part in DayPart.values)
                  ChoicePill(
                    label: '${part.label} ${part.range}',
                    semanticLabel:
                        '${part.label}, pukul ${part.start} sampai ${part.end}',
                    selected: _dayParts.contains(part),
                    onTap: () =>
                        setState(() => _dayParts = _toggled(_dayParts, part)),
                  ),
              ],
            ),
            if (high > low) ...[
              const SizedBox(height: 20),
              Text('Harga maksimum', style: context.text.titleMedium),
              const SizedBox(height: 4),
              Text(rupiah(_maxPrice), style: board(22)),
              Slider(
                min: low.toDouble(),
                max: high.toDouble(),
                divisions: (high - low) ~/ 5000,
                value: _maxPrice.toDouble(),
                semanticFormatterCallback: (v) => rupiah(v.round()),
                onChanged: (v) => setState(() => _maxPrice = v.round()),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              spacing: 12,
              children: [
                TextButton(
                  onPressed: () => setState(() {
                    _classes = {};
                    _dayParts = {};
                    _maxPrice = high;
                  }),
                  child: const Text('Hapus filter'),
                ),
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      ref.read(resultsFilterProvider.notifier).set(_filter);
                      Navigator.pop(context);
                    },
                    child: Text('Lihat $count pilihan'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
