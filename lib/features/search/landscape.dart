import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// The hills behind the search form. A train pulls in once, then stays.
class Landscape extends StatefulWidget {
  const Landscape({super.key});

  @override
  State<Landscape> createState() => _LandscapeState();
}

class _LandscapeState extends State<Landscape>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );
  late final _arrival = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isAnimating || _controller.isCompleted) return;
    context.reduceMotion ? _controller.value = 1 : _controller.forward();
  }

  @override
  void dispose() {
    _arrival.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: _LandscapePainter(_arrival, context.rail),
      ),
    ),
  );
}

class _LandscapePainter extends CustomPainter {
  _LandscapePainter(this.arrival, this.colors) : super(repaint: arrival);

  final Animation<double> arrival;
  final RailColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [colors.sky, colors.horizon],
          stops: const [.25, .85],
        ).createShader(Offset.zero & size),
    );
    canvas.drawCircle(
      Offset(w * .8, h * .5),
      h * .1,
      Paint()..color = colors.signal,
    );

    // Two volcanoes, then nearer rice terraces.
    final far = Paint()..color = colors.hillFar;
    canvas.drawPath(
      Path()
        ..moveTo(-w * .1, h)
        ..quadraticBezierTo(w * .14, h * .72, w * .24, h * .43)
        ..lineTo(w * .31, h * .43)
        ..quadraticBezierTo(w * .42, h * .74, w * .7, h)
        ..close(),
      far,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w * .38, h)
        ..quadraticBezierTo(w * .56, h * .8, w * .62, h * .58)
        ..lineTo(w * .67, h * .58)
        ..quadraticBezierTo(w * .8, h * .82, w * 1.1, h)
        ..close(),
      far,
    );
    final ground = h * .84;
    canvas.drawPath(
      Path()
        ..moveTo(0, h * .8)
        ..quadraticBezierTo(w * .3, h * .7, w * .6, h * .78)
        ..quadraticBezierTo(w * .85, h * .84, w, h * .76)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close(),
      Paint()..color = colors.hillNear,
    );

    // Viaduct.
    final stone = Paint()..color = colors.sign;
    canvas.drawRect(Rect.fromLTRB(0, ground, w, ground + 5), stone);
    for (var x = 18.0; x < w; x += 46) {
      canvas.drawRect(Rect.fromLTRB(x, ground, x + 7, h), stone);
    }

    _paintTrain(canvas, w, ground);
  }

  void _paintTrain(Canvas canvas, double w, double ground) {
    const car = 74.0, tall = 23.0, gap = 3.0, cars = 3;
    const length = car * cars + gap * (cars - 1);
    final front = -20 + (w * .66 + 20) * arrival.value;
    final body = Paint()..color = colors.onSign;
    final stripe = Paint()..color = colors.signal;
    final glass = Paint()..color = colors.sign;
    canvas.save();
    canvas.translate(front - length, ground - tall - 3);
    for (var i = 0; i < cars; i++) {
      final x = i * (car + gap);
      final lead = i == cars - 1;
      final shape = RRect.fromRectAndCorners(
        Rect.fromLTWH(x, 0, car, tall),
        topLeft: const Radius.circular(4),
        bottomLeft: const Radius.circular(3),
        topRight: Radius.circular(lead ? 20 : 4),
        bottomRight: Radius.circular(lead ? 7 : 3),
      );
      canvas.drawRRect(shape, body);
      canvas.save();
      canvas.clipRRect(shape);
      canvas.drawRect(Rect.fromLTWH(x, 15, car, 3.5), stripe);
      canvas.restore();
      for (var n = 0; n < (lead ? 4 : 5); n++) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x + 7 + n * 12.5, 5, 8.5, 6.5),
            const Radius.circular(1.5),
          ),
          glass,
        );
      }
      for (final wheel in [x + 13, x + 20, x + car - 20, x + car - 13]) {
        canvas.drawCircle(Offset(wheel, tall + .5), 2.6, glass);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LandscapePainter old) => old.colors != colors;
}
