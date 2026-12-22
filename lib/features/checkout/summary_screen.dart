import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import '../../widgets/trip_line.dart';
import 'payment_screen.dart';

class SummaryScreen extends ConsumerWidget {
  const SummaryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(bookingDraftProvider)!;
    final s = draft.schedule;
    return Scaffold(
      appBar: AppBar(title: const Text('Ringkasan')),
      body: PageBody(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            const StepLine(2),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.train, style: context.text.titleLarge),
                        const SizedBox(height: 2),
                        Text(
                          '${s.trainClass}, ${s.number}',
                          style: context.text.bodySmall,
                        ),
                        const SizedBox(height: 14),
                        TripLine(s),
                        const SizedBox(height: 10),
                        Text(longDate(toWib(s.departure))),
                        const SizedBox(height: 2),
                        Text(
                          '${s.from.name} ke ${s.to.name}',
                          style: context.text.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text('Penumpang', style: context.text.titleMedium),
                  const SizedBox(height: 4),
                  for (final (i, p) in draft.passengers.indexed) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Semantics(
                                  label:
                                      'Nomor identitas berakhiran '
                                      '${p.identity.substring(12)}',
                                  excludeSemantics: true,
                                  child: Text(
                                    p.maskedIdentity,
                                    style: context.text.bodySmall,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            '${draft.seats[i]?.coach} ${draft.seats[i]?.seat}',
                            style: board(18, color: context.colors.primary),
                          ),
                        ],
                      ),
                    ),
                    const Divider(),
                  ],
                  const SizedBox(height: 16),
                  _PriceRow(
                    '${draft.passengerCount} × ${rupiah(s.price)}',
                    rupiah(draft.total),
                  ),
                  const _PriceRow('Biaya layanan', 'Rp0'),
                  const SizedBox(height: 6),
                  _PriceRow('Total', rupiah(draft.total), strong: true),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomPanel(
        child: FilledButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const PaymentScreen()),
          ),
          child: const Text('Pilih pembayaran'),
        ),
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow(this.label, this.value, {this.strong = false});

  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: strong
                ? const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)
                : TextStyle(color: context.rail.muted),
          ),
        ),
        Text(
          value,
          style: strong ? board(24, color: context.colors.onSurface) : null,
        ),
      ],
    ),
  );
}
