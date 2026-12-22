import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support.dart';
import 'booking_flow_test.dart' show continueToPayment, openSeatMap, payButton;

/// Walks through every screen. A RenderFlex overflow anywhere fails the test.
void main() {
  for (final (name, size, scale, brightness) in [
    ('small phone', const Size(320, 568), 1.0, Brightness.light),
    ('small phone, large text', const Size(320, 640), 1.6, Brightness.dark),
    ('landscape', const Size(740, 360), 1.0, Brightness.light),
    ('tablet', const Size(900, 1200), 1.0, Brightness.dark),
  ]) {
    testWidgets('no overflow: $name', (tester) async {
      await pumpApp(
        tester,
        size: size,
        textScale: scale,
        brightness: brightness,
      );
      await openSeatMap(tester, passengers: 2);
      await tapFreeSeats(tester, 2);
      await continueToPayment(tester);
      await tester.tap(payButton());
      await tester.pumpAndSettle();
      await tapText(tester, 'Balik, lihat QR');
      await goBack(tester);
      expect(find.textContaining('Embun Pagi'), findsOneWidget);
    });
  }

  testWidgets('screens meet contrast and labelling guidelines', (tester) async {
    for (final brightness in Brightness.values) {
      final handle = tester.ensureSemantics();
      await pumpApp(tester, brightness: brightness);
      Future<void> check() async {
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      }

      await check();
      await tapText(tester, 'Cari kereta');
      await check();
      await tapText(tester, 'Embun Pagi');
      await tapFreeSeats(tester, 1);
      await check();
      await continueToPayment(tester);
      await check();
      handle.dispose();
    }
  });
}
