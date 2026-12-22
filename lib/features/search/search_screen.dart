import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../domain/schedule.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import '../results/results_screen.dart';
import '../settings/settings_sheet.dart';
import 'landscape.dart';
import 'station_sheet.dart';

class SearchScreen extends ConsumerWidget {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(searchProvider);
    final notifier = ref.read(searchProvider.notifier);
    final top = MediaQuery.paddingOf(context).top;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          SizedBox(
            // Short screens keep more room for the form.
            height:
                top + (MediaQuery.sizeOf(context).height * .22).clamp(120, 190),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const Landscape(),
                Positioned(
                  left: 16,
                  right: 8,
                  top: top + 8,
                  child: Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            'Kereta Kita',
                            maxLines: 1,
                            style: board(32, color: context.colors.onSurface),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Pengaturan dan simulasi',
                        icon: const Icon(Icons.tune_rounded),
                        color: context.colors.onSurface,
                        onPressed: () => showSettings(context),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          PageBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _StationSign(),
                const SizedBox(height: 20),
                const _Label('Tanggal berangkat'),
                _DateStrip(selected: query.date, onSelect: notifier.setDate),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _PassengerRow(
                    count: query.passengers,
                    onChanged: notifier.setPassengers,
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ResultsScreen(query),
                      ),
                    ),
                    child: const Text('Cari kereta'),
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'Aplikasi demo. Kereta, jadwal, dan harga fiktif.',
                    textAlign: TextAlign.center,
                    style: context.text.bodySmall,
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
    child: Semantics(
      container: true,
      header: true,
      child: Text(text, style: context.text.titleMedium),
    ),
  );
}

/// Origin and destination as one enamel sign.
class _StationSign extends ConsumerWidget {
  const _StationSign();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(searchProvider);
    final notifier = ref.read(searchProvider.notifier);
    final stations = ref.watch(stationsProvider);
    Station? find(String code) =>
        stations.value?.where((s) => s.code == code).firstOrNull;

    return Material(
      color: context.rail.sign,
      child: Column(
        children: [
          Container(height: 4, color: context.rail.signal),
          Stack(
            alignment: Alignment.centerRight,
            children: [
              Column(
                children: [
                  _SignRow(
                    label: 'Dari',
                    code: query.from,
                    station: find(query.from),
                    onTap: () => pickStation(
                      context,
                      title: 'Berangkat dari',
                      selected: query.from,
                      onPicked: notifier.setFrom,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 16, right: 80),
                    child: Divider(
                      color: context.rail.signMuted.withValues(alpha: .35),
                    ),
                  ),
                  _SignRow(
                    label: 'Ke',
                    code: query.to,
                    station: find(query.to),
                    onTap: () => pickStation(
                      context,
                      title: 'Tujuan',
                      selected: query.to,
                      onPicked: notifier.setTo,
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: IconButton.filled(
                  tooltip: 'Tukar stasiun asal dan tujuan',
                  style: IconButton.styleFrom(
                    backgroundColor: context.rail.onSign,
                    foregroundColor: RailColors.light.sign,
                    fixedSize: const Size(48, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.swap_vert_rounded),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    notifier.swap();
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SignRow extends StatelessWidget {
  const _SignRow({
    required this.label,
    required this.code,
    required this.station,
    required this.onTap,
  });

  final String label;
  final String code;
  final Station? station;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final rail = context.rail;
    return Semantics(
      button: true,
      label: '$label ${station?.name ?? code}, ${station?.city ?? ''}. Ubah',
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 80, 14),
          child: Row(
            children: [
              SizedBox(
                width: 84,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(code, style: board(40, color: rail.onSign)),
                ),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: context.reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  layoutBuilder: (child, previous) => Stack(
                    alignment: Alignment.centerLeft,
                    children: [...previous, ?child],
                  ),
                  child: Column(
                    key: ValueKey(station),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(color: rail.signMuted, fontSize: 13),
                      ),
                      Text(
                        station?.name ?? '…',
                        style: TextStyle(
                          color: rail.onSign,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DateStrip extends ConsumerWidget {
  const _DateStrip({required this.selected, required this.onSelect});

  final DateTime selected;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = wibDate(ref.watch(clockProvider)());
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.4,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            for (var i = 0; i < bookableDays; i++)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _DateTile(
                  date: today.add(Duration(days: i)),
                  today: i == 0,
                  selected: today.add(Duration(days: i)) == selected,
                  onSelect: onSelect,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DateTile extends StatelessWidget {
  const _DateTile({
    required this.date,
    required this.today,
    required this.selected,
    required this.onSelect,
  });

  final DateTime date;
  final bool today;
  final bool selected;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final color = selected ? context.rail.onSign : context.colors.onSurface;
    final small = TextStyle(
      fontSize: 12,
      color: selected ? context.rail.signMuted : context.rail.muted,
    );
    return Semantics(
      button: true,
      selected: selected,
      label: '${today ? 'Hari ini, ' : ''}${longDate(date)}',
      excludeSemantics: true,
      onTap: () => onSelect(date),
      child: Material(
        color: selected ? context.rail.sign : context.colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: selected ? context.rail.sign : context.rail.line,
            width: 1.5,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onSelect(date),
          child: Container(
            constraints: const BoxConstraints(minWidth: 58),
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
            child: Column(
              children: [
                Text(today ? 'Hari ini' : shortDay(date), style: small),
                Text('${date.day}', style: board(24, color: color)),
                Text(shortMonth(date), style: small),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PassengerRow extends StatelessWidget {
  const _PassengerRow({required this.count, required this.onChanged});

  final int count;
  final ValueChanged<int> onChanged;

  static ButtonStyle _style(BuildContext context) => IconButton.styleFrom(
    fixedSize: const Size(48, 48),
    foregroundColor: context.colors.primary,
    backgroundColor: context.colors.surface,
    side: BorderSide(color: context.rail.line, width: 1.5),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
  );

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Semantics(
          container: true,
          header: true,
          child: Text('Penumpang', style: context.text.titleMedium),
        ),
      ),
      IconButton.outlined(
        style: _style(context),
        tooltip: 'Kurangi penumpang',
        onPressed: count > 1 ? () => onChanged(count - 1) : null,
        icon: const Icon(Icons.remove),
      ),
      Semantics(
        container: true,
        liveRegion: true,
        label: '$count penumpang',
        excludeSemantics: true,
        child: SizedBox(
          width: 48,
          child: Text(
            '$count',
            textAlign: TextAlign.center,
            style: context.text.headlineSmall,
          ),
        ),
      ),
      IconButton.outlined(
        style: _style(context),
        tooltip: 'Tambah penumpang',
        onPressed: count < maxPassengers ? () => onChanged(count + 1) : null,
        icon: const Icon(Icons.add),
      ),
    ],
  );
}
