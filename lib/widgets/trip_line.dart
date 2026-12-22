import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../domain/schedule.dart';

/// Departure and arrival joined by a line, with the travel time on it.
class TripLine extends StatelessWidget {
  const TripLine(this.schedule, {super.key});

  final Schedule schedule;

  @override
  Widget build(BuildContext context) {
    final s = schedule;
    final days = wibDate(s.arrival).difference(wibDate(s.departure)).inDays;
    return Semantics(
      label:
          'Berangkat ${clockTime(s.departure)} dari ${s.from.name}, '
          'tiba ${clockTime(s.arrival)}${days > 0 ? ' hari berikutnya' : ''} '
          'di ${s.to.name}, ${spokenDuration(s.travelTime)}',
      excludeSemantics: true,
      // Leaves room for the line on small phones with large text.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.6,
        child: Row(
          children: [
            _Stop(clockTime(s.departure), s.from.code),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Column(
                  children: [
                    FittedBox(
                      child: Text(
                        duration(s.travelTime),
                        style: context.text.bodySmall,
                      ),
                    ),
                    const SizedBox(height: 4),
                    CustomPaint(
                      size: const Size(double.infinity, 10),
                      painter: _LinePainter(
                        context.colors.primary,
                        context.rail.signal,
                      ),
                    ),
                    FittedBox(
                      child: Text(
                        days > 0 ? '+$days hari' : ' ',
                        style: context.text.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _Stop(clockTime(s.arrival), s.to.code, end: true),
          ],
        ),
      ),
    );
  }
}

class _Stop extends StatelessWidget {
  const _Stop(this.time, this.code, {this.end = false});

  final String time;
  final String code;
  final bool end;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Column(
      crossAxisAlignment: end
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(time, style: board(26, color: context.colors.onSurface)),
        Text(code, style: context.text.bodySmall),
      ],
    ),
  );
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.color, this.end);

  final Color color;
  final Color end;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final line = Paint()
      ..color = color
      ..strokeWidth = 2;
    canvas.drawLine(Offset(4, y), Offset(size.width - 4, y), line);
    canvas.drawCircle(Offset(4, y), 4, line);
    canvas.drawCircle(Offset(size.width - 5, y), 5, line);
    canvas.drawCircle(Offset(size.width - 5, y), 3, Paint()..color = end);
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.color != color || old.end != end;
}
