import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kereta_kita/data/local_booking_repository.dart';
import 'package:kereta_kita/data/key_value_store.dart';

import '../support.dart';

Future<void> setNetwork(WidgetTester tester, String label) async {
  await tester.tap(find.byTooltip('Pengaturan dan simulasi'));
  await tester.pumpAndSettle();
  await tapText(tester, label);
  await tester.tapAt(const Offset(200, 20)); // Outside the sheet.
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('results load, fail and recover', (tester) async {
    await pumpApp(tester);
    await setNetwork(tester, 'Gagal');

    await tester.tap(find.text('Cari kereta'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.bySemanticsLabel('Mencari kereta'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Sinyal terputus'), findsOneWidget);

    // Still offline: retrying shows progress, then the same message.
    await tester.tap(find.text('Coba lagi'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.bySemanticsLabel('Mencari kereta'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Sinyal terputus'), findsOneWidget);

    await goBack(tester);
    await setNetwork(tester, 'Normal');
    await tapText(tester, 'Cari kereta');
    expect(find.text('Embun Pagi'), findsWidgets);
  });

  testWidgets('a route without trains says so', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('GMR'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'bandung');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ListTile));
    await tester.pumpAndSettle();
    await tester.tap(find.text('YK'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'SMT'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Cari kereta');
    expect(find.text('Belum ada kereta'), findsOneWidget);
  });

  testWidgets('filters can hide everything and be cleared', (tester) async {
    await pumpApp(tester);
    await tapText(tester, 'Cari kereta');
    await tester.tap(find.text('Filter'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Panorama');
    await tapText(tester, 'Pagi 06–12');
    await tapText(tester, 'Lihat 0 pilihan');
    expect(find.text('Filter (2)'), findsOneWidget);
    await tapText(tester, 'Hapus filter');
    expect(find.text('Embun Pagi'), findsWidgets);
  });

  testWidgets('picking the other station swaps the two', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('GMR'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'YK'));
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(find.text('YK')).dy,
      lessThan(tester.getCenter(find.text('GMR')).dy),
    );
  });

  testWidgets('no tickets yet', (tester) async {
    await pumpApp(tester);
    await tapText(tester, 'Tiket saya');
    expect(find.text('Belum ada tiket'), findsOneWidget);
  });

  testWidgets('unreadable saved tickets show an error, not a crash', (
    tester,
  ) async {
    final store = MemoryStore()
      ..values[LocalBookingRepository.storageKey] = '{broken';
    await pumpApp(tester, store: store);
    await tapText(tester, 'Tiket saya');
    expect(find.text('Data tidak dapat dibaca'), findsOneWidget);
  });
}
