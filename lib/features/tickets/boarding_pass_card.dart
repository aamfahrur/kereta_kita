import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../domain/booking.dart';
import 'qr_view.dart';

/// Paper stays paper: the ticket keeps its light colours in dark mode.
const _paper = Color(0xFFFFF9E8);
const _ink = Color(0xFF10261F);
const _inkSoft = Color(0xFF55675F);

/// Height of the part below the perforation. Measured from the bottom, so the
/// upper part can grow with the text without running into the tear line.
double _stubHeight(BuildContext context) =>
    128 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);

/// A ticket with two sides. [showBack] decides which one is up; changing it
/// turns the ticket around its vertical axis.
class BoardingPassCard extends StatefulWidget {
  const BoardingPassCard({
    super.key,
    required this.booking,
    required this.pass,
    required this.showBack,
    required this.onFlip,
  });

  final Booking booking;
  final BoardingPass pass;
  final bool showBack;
  final VoidCallback onFlip;

  @override
  State<BoardingPassCard> createState() => _BoardingPassCardState();
}

class _BoardingPassCardState extends State<BoardingPassCard>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
    value: widget.showBack ? 1 : 0,
  );
  late final _turn = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOutCubic,
  );

  @override
  void didUpdateWidget(BoardingPassCard old) {
    super.didUpdateWidget(old);
    if (old.showBack == widget.showBack) return;
    if (context.reduceMotion) {
      _controller.value = widget.showBack ? 1 : 0;
    } else {
      widget.showBack ? _controller.forward() : _controller.reverse();
    }
  }

  @override
  void dispose() {
    _turn.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    excludeFromSemantics: true, // The button below the card does the same.
    onTap: widget.onFlip,
    child: AnimatedBuilder(
      animation: _turn,
      builder: (context, _) {
        final angle = _turn.value * pi;
        final backUp = angle > pi / 2;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, .0011) // perspective
            ..rotateY(angle),
          // Both sides stay in the stack so the card keeps one size.
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              _side(!backUp, _Front(widget.booking, widget.pass)),
              Positioned.fill(
                child: _side(
                  backUp,
                  // Turned once more, or its text would read mirrored.
                  Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.rotationY(pi),
                    child: _Back(widget.booking, widget.pass),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );

  Widget _side(bool visible, Widget child) => Visibility(
    visible: visible,
    maintainSize: true,
    maintainAnimation: true,
    maintainState: true,
    child: child,
  );
}

class _Front extends StatelessWidget {
  const _Front(this.booking, this.pass);

  final Booking booking;
  final BoardingPass pass;

  @override
  Widget build(BuildContext context) {
    final s = booking.schedule;
    const sign = RailColors.light;
    final days = wibDate(s.arrival).difference(wibDate(s.departure)).inDays;
    final arrival = clockTime(s.arrival);

    final trip = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ColoredBox(
          color: sign.sign,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.train, style: board(24, color: sign.onSign)),
                const SizedBox(height: 2),
                Text(
                  '${s.trainClass}, ${s.number}',
                  style: TextStyle(color: sign.signMuted),
                ),
              ],
            ),
          ),
        ),
        Container(height: 5, color: sign.signal),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _Place(
                      s.from.code,
                      s.from.name,
                      clockTime(s.departure),
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: _ink,
                    semanticLabel: 'ke',
                  ),
                  Expanded(
                    child: _Place(
                      s.to.code,
                      s.to.name,
                      days > 0 ? '$arrival (+$days hari)' : arrival,
                      end: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _Field('Tanggal', longDate(toWib(s.departure))),
              const SizedBox(height: 12),
              _Field('Penumpang', pass.name),
            ],
          ),
        ),
      ],
    );
    final stub = SizedBox(
      height: _stubHeight(context),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            spacing: 28,
            children: [
              _Field('Gerbong', pass.seat.coach, size: 34),
              _Field('Kursi', pass.seat.seat, size: 34),
              _Field('Kode', booking.code, size: 34),
            ],
          ),
        ),
      ),
    );

    return ClipPath(
      clipper: _TicketClipper(_stubHeight(context)),
      child: ColoredBox(
        color: _paper,
        child: CustomPaint(
          foregroundPainter: _PerforationPainter(_stubHeight(context)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 480),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [trip, stub],
            ),
          ),
        ),
      ),
    );
  }
}

class _Place extends StatelessWidget {
  const _Place(this.code, this.name, this.time, {this.end = false});

  final String code;
  final String name;
  final String time;
  final bool end;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: end ? CrossAxisAlignment.end : CrossAxisAlignment.start,
    children: [
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(code, style: board(46, color: _ink)),
      ),
      Text(
        name,
        textAlign: end ? TextAlign.end : TextAlign.start,
        style: const TextStyle(color: _inkSoft, fontSize: 13),
      ),
      const SizedBox(height: 4),
      Text(time, style: board(22, color: _ink)),
    ],
  );
}

class _Field extends StatelessWidget {
  const _Field(this.label, this.value, {this.size = 18});

  final String label;
  final String value;
  final double size;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: _inkSoft, fontSize: 13)),
        Text(value, style: board(size, color: _ink)),
      ],
    ),
  );
}

class _Back extends StatelessWidget {
  const _Back(this.booking, this.pass);

  final Booking booking;
  final BoardingPass pass;

  @override
  Widget build(BuildContext context) => ClipPath(
    clipper: _TicketClipper(_stubHeight(context)),
    child: ColoredBox(
      color: _paper,
      child: CustomPaint(
        foregroundPainter: _PerforationPainter(_stubHeight(context)),
        child: LayoutBuilder(
          builder: (context, box) {
            final fold = box.maxHeight - _stubHeight(context);
            return Column(
              children: [
                SizedBox(
                  height: fold,
                  child: Center(
                    child: QrView(
                      // Says what it is, should anyone scan it.
                      'DEMO KERETA KITA|${booking.code}|${pass.seat.coach}'
                      '|${pass.seat.seat}|BUKAN TIKET ASLI',
                      size: min(fold - 48, box.maxWidth - 64),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: SizedBox(
                          width: box.maxWidth - 48,
                          child: Column(
                            children: [
                              Text(
                                booking.code,
                                style: board(
                                  32,
                                  color: _ink,
                                ).copyWith(letterSpacing: 4),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'QR contoh. Tidak berlaku untuk naik kereta.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: _inkSoft, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
}

/// Rounded corners and a notch at each end of the perforation.
class _TicketClipper extends CustomClipper<Path> {
  const _TicketClipper(this.stub);
  final double stub;

  @override
  Path getClip(Size size) {
    final y = size.height - stub;
    return Path.combine(
      PathOperation.difference,
      Path()..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(14)),
      ),
      Path()
        ..addOval(Rect.fromCircle(center: Offset(0, y), radius: 11))
        ..addOval(Rect.fromCircle(center: Offset(size.width, y), radius: 11)),
    );
  }

  @override
  bool shouldReclip(_TicketClipper old) => old.stub != stub;
}

class _PerforationPainter extends CustomPainter {
  const _PerforationPainter(this.stub);
  final double stub;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height - stub;
    final paint = Paint()
      ..color = _inkSoft.withValues(alpha: .5)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var x = 20.0; x < size.width - 18; x += 10) {
      canvas.drawLine(Offset(x, y), Offset(x + 4, y), paint);
    }
  }

  @override
  bool shouldRepaint(_PerforationPainter old) => old.stub != stub;
}
