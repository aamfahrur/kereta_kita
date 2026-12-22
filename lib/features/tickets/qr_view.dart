import 'package:flutter/material.dart';
import 'package:qr/qr.dart';

/// Always dark on white, in both themes, so scanners can read it.
class QrView extends StatelessWidget {
  const QrView(this.data, {super.key, required this.size});

  final String data;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: 'Kode QR contoh',
    child: CustomPaint(size: Size.square(size), painter: _QrPainter(data)),
  );
}

class _QrPainter extends CustomPainter {
  _QrPainter(this.data)
    : _image = QrImage(
        QrCode(
          payload: QrPayload.fromString(data),
          errorCorrectLevel: QrErrorCorrectLevel.medium,
        ),
      );

  final String data;
  final QrImage _image;

  @override
  void paint(Canvas canvas, Size size) {
    const quiet = 3;
    final count = _image.moduleCount;
    final cell = size.width / (count + quiet * 2);
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    final path = Path();
    for (var row = 0; row < count; row++) {
      for (var col = 0; col < count; col++) {
        if (_image.isDark(row, col)) {
          path.addRect(
            Rect.fromLTWH(
              (col + quiet) * cell,
              (row + quiet) * cell,
              cell,
              cell,
            ),
          );
        }
      }
    }
    // One path without anti-aliasing leaves no hairlines between modules.
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF10261F)
        ..isAntiAlias = false,
    );
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.data != data;
}
