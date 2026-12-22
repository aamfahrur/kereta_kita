import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../domain/booking_draft.dart';
import '../../domain/coach.dart';
import '../../domain/seat_ref.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import '../checkout/passengers_screen.dart';
import 'coach_view.dart';
import 'seat_shape.dart';
import 'train_strip.dart';

class SeatScreen extends ConsumerWidget {
  const SeatScreen({super.key});

  static const route = 'seats';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(bookingDraftProvider)!;
    final seatMap = seatMapProvider(draft.schedule);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 60,
        title: BarTitle(
          'Pilih kursi',
          '${draft.schedule.train}, ${draft.schedule.trainClass}',
        ),
      ),
      body: PageBody(
        child: Column(
          children: [
            // On a phone held sideways the seats need this height more.
            if (MediaQuery.sizeOf(context).height > 480) const StepLine(0),
            Expanded(
              child: switch (ref.watch(seatMap)) {
                AsyncData(:final value, isLoading: false) => _SeatMap(
                  coaches: value,
                  draft: draft,
                ),
                AsyncError(:final error, isLoading: false) =>
                  StateMessage.error(
                    error,
                    onRetry: () => ref.invalidate(seatMap),
                  ),
                _ => const LoadingBlocks(
                  label: 'Memuat denah kursi',
                  count: 6,
                  height: 72,
                ),
              },
            ),
          ],
        ),
      ),
      bottomNavigationBar: _SelectionPanel(draft),
    );
  }
}

class _SeatMap extends ConsumerStatefulWidget {
  const _SeatMap({required this.coaches, required this.draft});

  final List<Coach> coaches;
  final BookingDraft draft;

  @override
  ConsumerState<_SeatMap> createState() => _SeatMapState();
}

class _SeatMapState extends ConsumerState<_SeatMap> {
  /// Opens at the first chosen seat, or else at the first coach with room.
  late int _coach = () {
    final chosen = widget.draft.seats.nonNulls.firstOrNull?.coach;
    final index = widget.coaches.indexWhere(
      (c) => chosen == null
          ? c.available >= widget.draft.passengerCount
          : c.name == chosen,
    );
    return index < 0 ? 0 : index;
  }();
  late final _pages = PageController(initialPage: _coach);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _show(int index) {
    if (context.reduceMotion) {
      _pages.jumpToPage(index);
    } else {
      _pages.animateToPage(
        index,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final seats = widget.draft.seats;
    return Column(
      children: [
        TrainStrip(
          coaches: widget.coaches,
          current: _coach,
          chosen: {
            for (final c in widget.coaches)
              c.name: {
                for (final s in seats.nonNulls)
                  if (s.coach == c.name) s.seat,
              },
          },
          onSelect: _show,
        ),
        const SizedBox(height: 8),
        Expanded(
          child: PageView.builder(
            controller: _pages,
            itemCount: widget.coaches.length,
            onPageChanged: (i) => setState(() => _coach = i),
            itemBuilder: (context, i) {
              final coach = widget.coaches[i];
              return SingleChildScrollView(
                key: PageStorageKey(coach.name),
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
                child: Column(
                  children: [
                    const _Legend(),
                    const SizedBox(height: 10),
                    CoachView(
                      coach: coach,
                      holders: {
                        for (final (p, s) in seats.indexed)
                          if (s?.coach == coach.name) s!.seat: p + 1,
                      },
                      onTapSeat: (seat) {
                        HapticFeedback.selectionClick();
                        ref
                            .read(bookingDraftProvider.notifier)
                            .tapSeat(SeatRef(coach.name, seat));
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final rail = context.rail;
    Widget item(String label, Color fill, Color edge, {bool crossed = false}) =>
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomPaint(
              size: const Size(20, 20),
              painter: SeatPainter(fill: fill, edge: edge, crossed: crossed),
            ),
            const SizedBox(width: 6),
            Text(label, style: context.text.bodySmall),
          ],
        );
    // Every seat announces its own state, so a screen reader can skip this.
    return ExcludeSemantics(
      child: Wrap(
        spacing: 18,
        runSpacing: 4,
        alignment: WrapAlignment.center,
        children: [
          item('Tersedia', rail.seatFree.withValues(alpha: .16), rail.seatFree),
          item('Dipilih', rail.signal, rail.onSignal),
          item('Terisi', rail.seatTaken, rail.muted, crossed: true),
        ],
      ),
    );
  }
}

class _SelectionPanel extends ConsumerWidget {
  const _SelectionPanel(this.draft);

  final BookingDraft draft;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final many = draft.passengerCount > 1;
    final seat = draft.seats.first;
    final missing = draft.seats.where((s) => s == null).length;
    // Sideways, the slots share a line with the button.
    final wide = MediaQuery.sizeOf(context).width >= 600;
    final slots = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 8,
        children: [
          for (final (i, s) in draft.seats.indexed)
            _PassengerSlot(
              number: i + 1,
              seat: s,
              active: draft.active == i,
              onTap: () => ref.read(bookingDraftProvider.notifier).activate(i),
            ),
        ],
      ),
    );
    return BottomPanel(
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.5,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (many && !wide) ...[slots, const SizedBox(height: 10)],
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rupiah(draft.total),
                        style: board(22, color: context.colors.onSurface),
                      ),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          missing > 0
                              ? many
                                    ? '$missing kursi lagi'
                                    : 'Ketuk satu kursi'
                              : many
                              ? 'Semua kursi dipilih'
                              : '${seat!.coach}, kursi ${seat.seat}',
                          style: context.text.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                if (many && wide) ...[
                  Flexible(flex: 3, child: slots),
                  const SizedBox(width: 12),
                ],
                FilledButton(
                  onPressed: draft.seatsComplete
                      ? () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const PassengersScreen(),
                          ),
                        )
                      : null,
                  child: const Text('Isi data'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PassengerSlot extends StatelessWidget {
  const _PassengerSlot({
    required this.number,
    required this.seat,
    required this.active,
    required this.onTap,
  });

  final int number;
  final SeatRef? seat;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: active,
    label:
        'Penumpang $number, '
        '${seat == null ? 'belum memilih kursi' : '${seat!.coach} kursi ${seat!.seat}'}',
    excludeSemantics: true,
    onTap: onTap,
    child: Material(
      color: context.colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: active ? context.colors.primary : context.rail.line,
          width: active ? 2 : 1.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 82),
          padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  color: seat == null
                      ? context.colors.surfaceContainerHighest
                      : context.rail.signal,
                ),
                child: Text(
                  '$number',
                  textScaler: TextScaler.noScaling,
                  style: board(
                    16,
                    color: seat == null
                        ? context.colors.onSurface
                        : context.rail.onSignal,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                seat == null ? 'Pilih' : '${seat!.coach} ${seat!.seat}',
                style: TextStyle(
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
