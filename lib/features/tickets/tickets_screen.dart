import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../domain/booking.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import '../../widgets/trip_line.dart';
import 'ticket_screen.dart';

class TicketsScreen extends ConsumerWidget {
  const TicketsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => SafeArea(
    bottom: false,
    child: PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Semantics(
              header: true,
              child: Text('Tiket saya', style: context.text.headlineSmall),
            ),
          ),
          Expanded(
            child: switch (ref.watch(bookingsProvider)) {
              AsyncData(:final value) when value.isEmpty => const StateMessage(
                icon: Icons.confirmation_number_outlined,
                title: 'Belum ada tiket',
                message:
                    'Tiket yang Anda pesan tersimpan di sini dan bisa dibuka '
                    'tanpa internet.',
              ),
              AsyncData(:final value) => _TicketList(value),
              AsyncError(:final error, isLoading: false) => StateMessage.error(
                error,
                onRetry: () => ref.invalidate(bookingsProvider),
              ),
              _ => const LoadingBlocks(label: 'Memuat tiket'),
            },
          ),
        ],
      ),
    ),
  );
}

class _TicketList extends ConsumerWidget {
  const _TicketList(this.bookings);

  final List<Booking> bookings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider)();
    bool isPast(Booking b) => b.schedule.arrival.isBefore(now);
    final upcoming = bookings.where((b) => !isPast(b));
    final past = bookings.where(isPast).toList().reversed;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        for (final b in upcoming) _TicketTile(b),
        if (past.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 12),
            child: Text('Sudah selesai', style: context.text.titleMedium),
          ),
        for (final b in past) _TicketTile(b, faded: true),
      ],
    );
  }
}

class _TicketTile extends StatelessWidget {
  const _TicketTile(this.booking, {this.faded = false});

  final Booking booking;
  final bool faded;

  @override
  Widget build(BuildContext context) {
    final s = booking.schedule;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Opacity(
        opacity: faded ? .65 : 1,
        child: MergeSemantics(
          child: Semantics(
            button: true,
            child: Panel(
              padding: EdgeInsets.zero,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => TicketScreen(booking)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    color: context.rail.sign,
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            mediumDate(toWib(s.departure)),
                            style: board(18, color: context.rail.onSign),
                          ),
                        ),
                        Text(
                          booking.code,
                          style: board(18, color: context.rail.signal),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TripLine(s),
                        const SizedBox(height: 8),
                        Text(
                          '${s.train}, ${s.trainClass}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Kursi ${booking.passes.map((p) => '${p.seat.coach} ${p.seat.seat}').join(', ')}',
                          style: context.text.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
