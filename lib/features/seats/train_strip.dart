import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../domain/coach.dart';

/// The whole train lying on its side, one small floor plan per coach. It shows
/// where free seats are and switches coaches.
class TrainStrip extends StatelessWidget {
  const TrainStrip({
    super.key,
    required this.coaches,
    required this.current,
    required this.chosen,
    required this.onSelect,
  });

  final List<Coach> coaches;
  final int current;

  /// Chosen seats by coach name.
  final Map<String, Set<String>> chosen;
  final ValueChanged<int> onSelect;

  static const _dot = 5.0;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.3,
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: CustomPaint(
              size: Size(30, _height),
              painter: _NosePainter(context.rail.sign, context.rail.signal),
            ),
          ),
          for (final (i, coach) in coaches.indexed) _coach(context, i, coach),
        ],
      ),
    ),
  );

  double get _height =>
      coaches.map((c) => c.layout.length).reduce((a, b) => a > b ? a : b) *
          _dot +
      12;

  Widget _coach(BuildContext context, int index, Coach coach) {
    final selected = index == current;
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Semantics(
        button: true,
        selected: selected,
        label:
            'Gerbong ${index + 1}, ${coach.name}, '
            '${coach.available} kursi kosong',
        excludeSemantics: true,
        onTap: () => onSelect(index),
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: () => onSelect(index),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Column(
              children: [
                CustomPaint(
                  size: Size(coach.rows * _dot + 14, _height),
                  painter: _MiniCoachPainter(
                    coach: coach,
                    chosen: chosen[coach.name] ?? const {},
                    selected: selected,
                    rail: context.rail,
                    floor: context.colors.surface,
                    border: selected
                        ? context.colors.primary
                        : context.rail.line,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${coach.name}: ${coach.available}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                    color: selected
                        ? context.colors.onSurface
                        : context.rail.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniCoachPainter extends CustomPainter {
  const _MiniCoachPainter({
    required this.coach,
    required this.chosen,
    required this.selected,
    required this.rail,
    required this.floor,
    required this.border,
  });

  final Coach coach;
  final Set<String> chosen;
  final bool selected;
  final RailColors rail;
  final Color floor;
  final Color border;

  @override
  void paint(Canvas canvas, Size size) {
    const dot = TrainStrip._dot;
    final shell = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(1),
      const Radius.circular(5),
    );
    canvas.drawRRect(shell, Paint()..color = floor);
    canvas.drawRRect(
      shell,
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke
        ..strokeWidth = selected ? 2.5 : 1.5,
    );
    final top = (size.height - coach.layout.length * dot) / 2;
    for (var row = 1; row <= coach.rows; row++) {
      for (var c = 0; c < coach.layout.length; c++) {
        final seat = coach.seatAt(row, c);
        if (seat == null) continue;
        // The front of the train points left, and column A lies at the bottom.
        final cell = Rect.fromLTWH(
          7 + (row - 1) * dot,
          top + (coach.layout.length - 1 - c) * dot,
          dot,
          dot,
        );
        final mine = chosen.contains(seat);
        canvas.drawRect(
          mine ? cell.inflate(.8) : cell.deflate(.7),
          Paint()
            ..color = mine
                ? rail.signal
                : coach.booked.contains(seat)
                ? rail.seatTaken
                : rail.seatFree,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_MiniCoachPainter old) => true;
}

class _NosePainter extends CustomPainter {
  const _NosePainter(this.body, this.stripe);

  final Color body;
  final Color stripe;

  @override
  void paint(Canvas canvas, Size size) {
    final shape = RRect.fromRectAndCorners(
      (Offset.zero & size).deflate(1),
      topLeft: const Radius.circular(18),
      bottomLeft: const Radius.circular(18),
      topRight: const Radius.circular(4),
      bottomRight: const Radius.circular(4),
    );
    canvas.drawRRect(shape, Paint()..color = body);
    canvas.drawRect(
      Rect.fromLTWH(size.width - 9, 1, 4, size.height - 2),
      Paint()..color = stripe,
    );
  }

  @override
  bool shouldRepaint(_NosePainter old) =>
      old.body != body || old.stripe != stripe;
}
