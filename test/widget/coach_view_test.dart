import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kereta_kita/core/theme.dart';
import 'package:kereta_kita/domain/coach.dart';
import 'package:kereta_kita/features/seats/coach_view.dart';

void main() {
  Future<List<String>> pumpCoach(
    WidgetTester tester,
    Coach coach, {
    Map<String, int> holders = const {},
    double width = 360,
  }) async {
    final taps = <String>[];
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: railTheme(Brightness.light),
        home: Scaffold(
          body: SingleChildScrollView(
            child: CoachView(
              coach: coach,
              holders: holders,
              onTapSeat: taps.add,
            ),
          ),
        ),
      ),
    );
    return taps;
  }

  testWidgets('draws a layout no bundled class uses', (tester) async {
    final coach = Coach(
      name: 'NEW-1',
      rows: 3,
      layout: const ['A', '_', 'B', 'C', '_', 'D'],
      missing: const {'3D'},
    );
    await pumpCoach(tester, coach);
    expect(find.byType(SeatButton), findsNWidgets(11));

    double x(String seat) => tester.getCenter(find.text(seat)).dx;
    final gapAtAisle = x('1B') - x('1A'), gapInside = x('1C') - x('1B');
    expect(gapAtAisle, greaterThan(gapInside + 20));
  });

  testWidgets('tells a screen reader number, position and state', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final coach = Coach(
      name: 'E-1',
      rows: 1,
      layout: const ['A', 'B', 'C', '_', 'D'],
      booked: const {'1B'},
    );
    final taps = await pumpCoach(tester, coach, holders: {'1C': 2});

    expect(
      tester.getSemantics(find.bySemanticsLabel(RegExp('^Kursi 1A'))),
      isSemantics(
        label: 'Kursi 1A, dekat jendela, tersedia',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel(RegExp('^Kursi 1B'))),
      isSemantics(
        label: 'Kursi 1B, tengah, terisi',
        hasEnabledState: true,
        isEnabled: false,
        hasTapAction: false,
      ),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel(RegExp('^Kursi 1C'))),
      isSemantics(
        label: 'Kursi 1C, dekat lorong, dipilih untuk penumpang 2',
        isSelected: true,
      ),
    );

    await tester.tap(find.bySemanticsLabel(RegExp('^Kursi 1B')));
    await tester.tap(find.bySemanticsLabel(RegExp('^Kursi 1D')));
    expect(taps, ['1D'], reason: 'a taken seat ignores taps');
    handle.dispose();
  });

  testWidgets('keeps 44 px targets with five seats on a 320 px phone', (
    tester,
  ) async {
    final coach = Coach(
      name: 'E-1',
      rows: 2,
      layout: const ['A', 'B', 'C', '_', 'D', 'E'],
    );
    await pumpCoach(tester, coach, width: 320 - 24);
    for (final seat in tester.widgetList(find.byType(SeatButton))) {
      final size = tester.getSize(find.byWidget(seat));
      expect(size.shortestSide, greaterThanOrEqualTo(44));
    }
  });
}
