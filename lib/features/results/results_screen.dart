import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../domain/results_filter.dart';
import '../../domain/schedule.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import '../../widgets/trip_line.dart';
import '../seats/seat_screen.dart';
import 'filter_sheet.dart';

class ResultsScreen extends ConsumerWidget {
  const ResultsScreen(this.query, {super.key});

  final SearchQuery query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedules = ref.watch(schedulesProvider(query));
    final stations = ref.watch(stationsProvider).value;
    String city(String code) =>
        stations?.where((s) => s.code == code).firstOrNull?.city ?? code;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        title: BarTitle(
          '${city(query.from)} – ${city(query.to)}',
          '${mediumDate(query.date)}, ${query.passengers} penumpang',
        ),
      ),
      body: PageBody(
        child: switch (schedules) {
          AsyncData(:final value) when value.isEmpty => StateMessage(
            icon: Icons.train_outlined,
            title: 'Belum ada kereta',
            message:
                'Tidak ada kereta langsung untuk rute dan tanggal ini. '
                'Coba tanggal atau stasiun lain.',
            actionLabel: 'Ubah pencarian',
            onAction: () => Navigator.pop(context),
          ),
          AsyncData(:final value) => _Results(query: query, all: value),
          AsyncError(:final error, isLoading: false) => StateMessage.error(
            error,
            onRetry: () => ref.invalidate(schedulesProvider(query)),
          ),
          _ => const LoadingBlocks(label: 'Mencari kereta', height: 160),
        },
      ),
    );
  }
}

class _Results extends ConsumerWidget {
  const _Results({required this.query, required this.all});

  final SearchQuery query;
  final List<Schedule> all;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(resultsFilterProvider);
    final notifier = ref.read(resultsFilterProvider.notifier);
    final shown = filter.apply(all);
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Row(
            spacing: 8,
            children: [
              ChoicePill(
                icon: Icons.filter_list_rounded,
                label: filter.activeCount == 0
                    ? 'Filter'
                    : 'Filter (${filter.activeCount})',
                semanticLabel: 'Filter, ${filter.activeCount} aktif',
                selected: filter.activeCount > 0,
                onTap: () => showFilterSheet(context, all),
              ),
              for (final sort in SortOrder.values)
                ChoicePill(
                  label: sort.label,
                  semanticLabel: 'Urutkan ${sort.label}',
                  selected: filter.sort == sort,
                  onTap: () => notifier.set(filter.withSort(sort)),
                ),
            ],
          ),
        ),
        Expanded(
          child: shown.isEmpty
              ? StateMessage(
                  icon: Icons.filter_list_off_rounded,
                  title: 'Tidak ada yang cocok',
                  message:
                      '${all.length} pilihan tersembunyi oleh filter Anda.',
                  actionLabel: 'Hapus filter',
                  onAction: notifier.reset,
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: shown.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => _ScheduleCard(
                    key: ValueKey(shown[i].id),
                    schedule: shown[i],
                    passengers: query.passengers,
                  ),
                ),
        ),
      ],
    );
  }
}

class _ScheduleCard extends ConsumerWidget {
  const _ScheduleCard({
    super.key,
    required this.schedule,
    required this.passengers,
  });

  final Schedule schedule;
  final int passengers;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = schedule;
    final open = s.available >= passengers;
    final availability = s.available == 0
        ? 'Habis'
        : !open || s.available <= 20
        ? 'Sisa ${s.available} kursi'
        : 'Tersedia';
    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: open,
        child: Opacity(
          opacity: open ? 1 : .6,
          child: Panel(
            onTap: open
                ? () {
                    ref
                        .read(bookingDraftProvider.notifier)
                        .start(s, passengers);
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        settings: const RouteSettings(name: SeatScreen.route),
                        builder: (_) => const SeatScreen(),
                      ),
                    );
                  }
                : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(s.train, style: context.text.titleMedium),
                    Text(s.number, style: context.text.bodySmall),
                  ],
                ),
                const SizedBox(height: 10),
                TripLine(s),
                const SizedBox(height: 8),
                const Divider(),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.trainClass,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          availability,
                          style: context.text.bodySmall!.copyWith(
                            color: availability == 'Tersedia'
                                ? null
                                : context.colors.error,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      rupiah(s.price),
                      style: board(22, color: context.colors.onSurface),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
