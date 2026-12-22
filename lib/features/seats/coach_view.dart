import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../domain/coach.dart';
import 'seat_shape.dart';

/// Draws any [Coach] as an interactive floor plan.
///
/// Nothing here knows about travel classes. Columns, aisles, rows and gaps all
/// come from [Coach.layout], [Coach.rows] and [Coach.missing].
class CoachView extends StatelessWidget {
  const CoachView({
    super.key,
    required this.coach,
    required this.holders,
    required this.onTapSeat,
  });

  final Coach coach;

  /// Seat to passenger number (from 1), for seats chosen in this booking.
  final Map<String, int> holders;
  final ValueChanged<String> onTapSeat;

  static const _wall = 16.0;
  static const _maxSeat = 58.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final aisles = coach.layout.where((c) => c == Coach.aisle).length;
      final columns = coach.layout.length - aisles;
      final space = constraints.maxWidth - 2 * _wall;
      final aisle = (space * .11).clamp(24.0, 44.0);
      final seat = min(_maxSeat, (space - aisles * aisle) / columns);
      double widthOf(String c) => c == Coach.aisle ? aisle : seat;

      return Center(
        child: Semantics(
          container: true,
          explicitChildNodes: true,
          label:
              'Denah gerbong ${coach.name}, ${coach.rows} baris, '
              '${coach.available} kursi kosong',
          child: CustomPaint(
            painter: _BodyPainter(
              rows: coach.rows,
              rowHeight: seat,
              wall: context.colors.primary,
              floor: context.colors.surface,
              glass: context.rail.glass,
              end: context.rail.line,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: _wall,
                vertical: _BodyPainter.cap,
              ),
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.2,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ExcludeSemantics(
                      child: SizedBox(
                        height: _BodyPainter.header,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (final c in coach.layout)
                              SizedBox(
                                width: widthOf(c),
                                child: Text(
                                  c == Coach.aisle ? '' : c,
                                  textAlign: TextAlign.center,
                                  style: board(16, color: context.rail.muted),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    for (var row = 1; row <= coach.rows; row++)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var c = 0; c < coach.layout.length; c++)
                            SizedBox(
                              width: widthOf(coach.layout[c]),
                              height: seat,
                              child: _cell(context, row, c),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget? _cell(BuildContext context, int row, int column) {
    if (coach.layout[column] == Coach.aisle) {
      return ExcludeSemantics(
        child: Center(
          child: Text(
            '$row',
            style: board(
              14,
              color: context.rail.muted,
              weight: FontWeight.w400,
            ),
          ),
        ),
      );
    }
    final seat = coach.seatAt(row, column);
    if (seat == null) return null;
    final position = [
      if (coach.isWindow(column)) 'dekat jendela',
      if (coach.isAisle(column)) 'dekat lorong',
    ];
    return SeatButton(
      key: ValueKey('${coach.name}/$seat'),
      seat: seat,
      position: position.isEmpty ? 'tengah' : position.join(' dan '),
      taken: coach.booked.contains(seat),
      passenger: holders[seat],
      onTap: () => onTapSeat(seat),
    );
  }
}

class SeatButton extends StatefulWidget {
  const SeatButton({
    super.key,
    required this.seat,
    required this.position,
    required this.taken,
    required this.passenger,
    required this.onTap,
  });

  final String seat;
  final String position;
  final bool taken;
  final int? passenger;
  final VoidCallback onTap;

  @override
  State<SeatButton> createState() => _SeatButtonState();
}

class _SeatButtonState extends State<SeatButton>
    with SingleTickerProviderStateMixin {
  bool get _selected => widget.passenger != null;

  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
    reverseDuration: const Duration(milliseconds: 160),
    value: _selected ? 1 : 0,
  );

  /// A small hop that ends where it started.
  late final _scale = TweenSequence([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.14), weight: 45),
    TweenSequenceItem(tween: Tween(begin: 1.14, end: 1.0), weight: 55),
  ]).animate(_controller);

  @override
  void didUpdateWidget(SeatButton old) {
    super.didUpdateWidget(old);
    if ((old.passenger != null) == _selected) return;
    if (context.reduceMotion) {
      _controller.value = _selected ? 1 : 0;
    } else {
      _selected ? _controller.forward() : _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rail = context.rail;
    final surface = context.colors.surface;
    final free = Color.alphaBlend(
      rail.seatFree.withValues(alpha: .16),
      surface,
    );
    final status = widget.taken
        ? 'terisi'
        : _selected
        ? 'dipilih untuk penumpang ${widget.passenger}'
        : 'tersedia';

    return Semantics(
      container: true,
      button: true,
      enabled: !widget.taken,
      selected: _selected,
      label: 'Kursi ${widget.seat}, ${widget.position}, $status',
      excludeSemantics: true,
      onTap: widget.taken ? null : widget.onTap,
      child: InkWell(
        onTap: widget.taken ? null : widget.onTap,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final t = _controller.value;
            return Transform.scale(
              scale: _scale.value,
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: CustomPaint(
                  painter: SeatPainter(
                    fill: widget.taken
                        ? rail.seatTaken
                        : Color.lerp(free, rail.signal, t)!,
                    edge: widget.taken
                        ? rail.muted.withValues(alpha: .55)
                        : Color.lerp(rail.seatFree, rail.onSignal, t)!,
                    crossed: widget.taken,
                  ),
                  child: child,
                ),
              ),
            );
          },
          child: widget.taken
              ? const SizedBox.expand()
              : Align(
                  alignment: const Alignment(0, .24),
                  child: Text(
                    _selected ? '${widget.passenger}' : widget.seat,
                    style: board(
                      _selected ? 20 : 14,
                      color: _selected
                          ? rail.onSignal
                          : context.colors.onSurface,
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

/// The coach shell: walls with a window per row, and a door at each end.
class _BodyPainter extends CustomPainter {
  const _BodyPainter({
    required this.rows,
    required this.rowHeight,
    required this.wall,
    required this.floor,
    required this.glass,
    required this.end,
  });

  static const cap = 18.0;
  static const header = 26.0;

  final int rows;
  final double rowHeight;
  final Color wall;
  final Color floor;
  final Color glass;
  final Color end;

  @override
  void paint(Canvas canvas, Size size) {
    final shell = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(2.5),
      const Radius.circular(22),
    );
    canvas.drawRRect(shell, Paint()..color = floor);
    canvas.drawRRect(
      shell,
      Paint()
        ..color = wall
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );

    final pane = Paint()
      ..color = glass
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    for (var row = 0; row < rows; row++) {
      final top = cap + header + row * rowHeight + rowHeight * .24;
      final bottom = top + rowHeight * .52;
      for (final x in [2.5, size.width - 2.5]) {
        canvas.drawLine(Offset(x, top), Offset(x, bottom), pane);
      }
    }

    // Gangway doors in the middle of both ends.
    final door = Paint()
      ..color = end
      ..strokeWidth = 5;
    for (final y in [2.5, size.height - 2.5]) {
      canvas.drawLine(
        Offset(size.width / 2 - 20, y),
        Offset(size.width / 2 + 20, y),
        door,
      );
    }
  }

  @override
  bool shouldRepaint(_BodyPainter old) =>
      old.rows != rows ||
      old.rowHeight != rowHeight ||
      old.wall != wall ||
      old.floor != floor ||
      old.glass != glass;
}
