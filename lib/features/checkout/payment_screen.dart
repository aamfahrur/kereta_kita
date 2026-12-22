import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../domain/booking.dart';
import '../../domain/failures.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import '../home_shell.dart';
import '../seats/seat_screen.dart';
import '../tickets/ticket_screen.dart';

const _methods = [
  (
    name: 'Dompet Contoh',
    note: 'Dompet digital fiktif',
    icon: Icons.account_balance_wallet_outlined,
  ),
  (
    name: 'Transfer Contoh',
    note: 'Rekening virtual fiktif',
    icon: Icons.account_balance_outlined,
  ),
  (
    name: 'Kartu Contoh',
    note: 'Tanpa nomor kartu',
    icon: Icons.credit_card_rounded,
  ),
];

class PaymentScreen extends ConsumerStatefulWidget {
  const PaymentScreen({super.key});

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  String _method = _methods.first.name;

  void _openTicket(Booking booking) {
    Navigator.of(context)
      ..pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const HomeShell(initialTab: 1)),
        (_) => false,
      )
      ..push(
        MaterialPageRoute<void>(
          builder: (_) => TicketScreen(booking, justBooked: true),
        ),
      );
  }

  void _chooseAgain(SeatTakenFailure failure) {
    final draft = ref.read(bookingDraftProvider)!;
    ref.read(bookingDraftProvider.notifier).release(failure.seats);
    ref.invalidate(seatMapProvider(draft.schedule));
    Navigator.of(context).popUntil(ModalRoute.withName(SeatScreen.route));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(paymentProvider, (_, next) {
      if (next case AsyncData(value: final booking?)) _openTicket(booking);
    });
    final draft = ref.watch(bookingDraftProvider)!;
    final payment = ref.watch(paymentProvider);
    final busy = payment.isLoading;

    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(title: const Text('Pembayaran')),
        body: PageBody(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              const StepLine(3),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 6, 16, 20),
                child: SimulationNotice(),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (payment case AsyncError(
                      :final error,
                      isLoading: false,
                    )) ...[
                      _PaymentError(error, onChooseAgain: _chooseAgain),
                      const SizedBox(height: 20),
                    ],
                    Text('Metode', style: context.text.titleMedium),
                    const SizedBox(height: 10),
                    for (final m in _methods)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: ChoiceTile(
                          icon: m.icon,
                          title: m.name,
                          subtitle: m.note,
                          selected: _method == m.name,
                          onTap: busy
                              ? null
                              : () => setState(() => _method = m.name),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: BottomPanel(
          child: FilledButton(
            onPressed: busy || payment.error is SeatTakenFailure
                ? null
                : () => ref.read(paymentProvider.notifier).pay(_method),
            child: busy
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: context.colors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Flexible(child: Text('Memproses simulasi')),
                    ],
                  )
                : Text(
                    'Simulasikan bayar ${rupiah(draft.total)}',
                    textAlign: TextAlign.center,
                  ),
          ),
        ),
      ),
    );
  }
}

/// Impossible to miss: hazard stripes and a plain statement.
class SimulationNotice extends StatelessWidget {
  const SimulationNotice({super.key});

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: ColoredBox(
        color: context.rail.signal,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CustomPaint(
              size: const Size(double.infinity, 12),
              painter: _StripePainter(context.rail.onSignal),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pembayaran simulasi',
                    style: board(22, color: context.rail.onSignal),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tidak ada uang yang ditagih dan tidak ada data '
                    'pembayaran yang diminta.',
                    style: TextStyle(
                      color: context.rail.onSignal,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _StripePainter extends CustomPainter {
  const _StripePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final paint = Paint()..color = color;
    const step = 24.0;
    for (var x = -step; x < size.width + step; x += step) {
      canvas.drawPath(
        Path()
          ..moveTo(x, size.height)
          ..lineTo(x + size.height, 0)
          ..lineTo(x + size.height + step / 2, 0)
          ..lineTo(x + step / 2, size.height)
          ..close(),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_StripePainter old) => old.color != color;
}

class _PaymentError extends StatelessWidget {
  const _PaymentError(this.error, {required this.onChooseAgain});

  final Object error;
  final ValueChanged<SeatTakenFailure> onChooseAgain;

  @override
  Widget build(BuildContext context) {
    final (title, message) = switch (error) {
      SeatTakenFailure(:final seats) => (
        'Kursi keduluan',
        'Kursi ${seats.map((s) => '${s.coach} ${s.seat}').join(', ')} baru '
            'saja diambil orang lain. Data penumpang Anda tetap tersimpan.',
      ),
      ConnectionFailure() => (
        'Pembayaran belum terkirim',
        'Koneksi terputus dan tiket belum dibuat. Kursi pilihan Anda masih '
            'ada, silakan coba lagi.',
      ),
      _ => (
        'Tiket gagal disimpan',
        'Ada yang salah saat membuat tiket. Silakan coba lagi.',
      ),
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: context.colors.error, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: board(18, color: context.colors.error)),
            const SizedBox(height: 4),
            Text(message, style: const TextStyle(height: 1.35)),
            if (error case final SeatTakenFailure failure) ...[
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => onChooseAgain(failure),
                child: const Text('Pilih kursi lain'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
