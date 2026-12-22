import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../domain/booking.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import 'boarding_pass_card.dart';

class TicketScreen extends ConsumerStatefulWidget {
  const TicketScreen(this.booking, {super.key, this.justBooked = false});

  final Booking booking;
  final bool justBooked;

  @override
  ConsumerState<TicketScreen> createState() => _TicketScreenState();
}

class _TicketScreenState extends ConsumerState<TicketScreen> {
  int _pass = 0;
  bool _back = false;

  void _flip() {
    HapticFeedback.lightImpact();
    setState(() => _back = !_back);
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus tiket ini?'),
        content: const Text(
          'Tiket dihapus dari perangkat dan kursinya kosong kembali.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: context.colors.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(bookingsProvider.notifier).delete(widget.booking.code);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final booking = widget.booking;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.justBooked ? 'Tiket siap' : 'Tiket'),
        actions: [
          IconButton(
            tooltip: 'Hapus tiket',
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: _delete,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (booking.passes.length > 1)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final (i, p) in booking.passes.indexed)
                          ChoicePill(
                            label: p.seat.seat,
                            semanticLabel: 'Tiket ${p.name}',
                            selected: _pass == i,
                            onTap: () => setState(() => _pass = i),
                          ),
                      ],
                    ),
                  ),
                BoardingPassCard(
                  booking: booking,
                  pass: booking.passes[_pass],
                  showBack: _back,
                  onFlip: _flip,
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _flip,
                  icon: const Icon(Icons.flip_rounded),
                  label: Text(_back ? 'Lihat sisi depan' : 'Balik, lihat QR'),
                ),
                const SizedBox(height: 16),
                Text(
                  '${rupiah(booking.total)} dengan ${booking.paymentMethod} '
                  '(simulasi). Tersimpan di perangkat ini.',
                  textAlign: TextAlign.center,
                  style: context.text.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
