import 'package:flutter/material.dart';

/// A seat seen from above, facing up: headrest, cushion and two armrests.
class SeatPainter extends CustomPainter {
  const SeatPainter({
    required this.fill,
    required this.edge,
    this.crossed = false,
  });

  final Color fill;
  final Color edge;

  /// Marks a taken seat with a shape, not only with a colour.
  final bool crossed;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final body = Paint()..color = fill;
    final outline = Paint()
      ..color = edge
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    RRect box(double l, double t, double r, double b, double radius) =>
        RRect.fromRectAndRadius(
          Rect.fromLTRB(w * l, h * t, w * r, h * b),
          Radius.circular(w * radius),
        );

    final cushion = box(.12, .2, .88, .95, .14);
    canvas.drawRRect(cushion, body);
    canvas.drawRRect(cushion, outline);
    for (final arm in [
      box(.03, .42, .17, .86, .07),
      box(.83, .42, .97, .86, .07),
    ]) {
      canvas.drawRRect(arm, body);
      canvas.drawRRect(arm, outline);
    }
    final headrest = box(.2, .05, .8, .27, .09);
    canvas.drawRRect(headrest, body);
    canvas.drawRRect(headrest, outline);

    if (crossed) {
      final stroke = Paint()
        ..color = edge
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(w * .37, h * .47),
        Offset(w * .63, h * .73),
        stroke,
      );
      canvas.drawLine(
        Offset(w * .63, h * .47),
        Offset(w * .37, h * .73),
        stroke,
      );
    }
  }

  @override
  bool shouldRepaint(SeatPainter old) =>
      old.fill != fill || old.edge != edge || old.crossed != crossed;
}
