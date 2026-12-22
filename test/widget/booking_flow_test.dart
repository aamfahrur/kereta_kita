import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support.dart';
import 'states_test.dart' show setNetwork;

Future<void> openSeatMap(WidgetTester tester, {int passengers = 1}) async {
  await tester.scrollUntilVisible(
    find.byTooltip('Tambah penumpang'),
    100,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
  for (var i = 1; i < passengers; i++) {
    await tester.tap(find.byTooltip('Tambah penumpang'));
    await tester.pumpAndSettle();
  }
  await tapText(tester, 'Cari kereta');
  await tapText(tester, 'Embun Pagi');
}

Future<void> continueToPayment(WidgetTester tester) async {
  await tapText(tester, 'Isi data');
  await tapText(tester, 'Isi dengan data contoh');
  await tapText(tester, 'Lihat ringkasan');
  await tapText(tester, 'Pilih pembayaran');
}

Finder payButton() => find.textContaining('Simulasikan bayar');

void main() {
  testWidgets(
    'books two seats, from search to a ticket that survives restart',
    (tester) async {
      final store = await pumpApp(tester);
      await openSeatMap(tester, passengers: 2);

      FilledButton next() => tester.widget(find.byType(FilledButton));
      expect(next().onPressed, isNull);
      final seats = await tapFreeSeats(tester, 2);
      expect(find.text('Semua kursi dipilih'), findsOneWidget);
      expect(next().onPressed, isNotNull);

      // Empty passenger data does not get through.
      await tapText(tester, 'Isi data');
      await tapText(tester, 'Lihat ringkasan');
      expect(find.text('Isi nama sesuai kartu identitas'), findsNWidgets(2));
      await tapText(tester, 'Isi dengan data contoh');
      expect(find.text('Isi nama sesuai kartu identitas'), findsNothing);
      await tapText(tester, 'Lihat ringkasan');

      expect(find.text('Rani Prameswari'), findsOneWidget);
      expect(find.text('Bagas Wicaksono'), findsOneWidget);
      for (final seat in seats) {
        expect(find.textContaining(' $seat'), findsWidgets);
      }
      await tapText(tester, 'Pilih pembayaran');

      expect(find.text('Pembayaran simulasi'), findsOneWidget);
      await tapText(tester, 'Kartu Contoh');
      // A double tap must not book twice.
      await tester.tap(payButton());
      await tester.tap(payButton());
      await tester.pumpAndSettle();

      expect(find.text('Tiket siap'), findsOneWidget);
      expect(find.text('Rani Prameswari'), findsOneWidget);
      expect(find.bySemanticsLabel('Kode QR contoh'), findsNothing);
      await tapText(tester, 'Balik, lihat QR');
      expect(find.bySemanticsLabel('Kode QR contoh'), findsOneWidget);
      await tapText(tester, 'Lihat sisi depan');
      await tapText(tester, seats.last);
      expect(find.text('Bagas Wicaksono'), findsOneWidget);

      // A new app on the same storage.
      await pumpApp(tester, store: store);
      await tapText(tester, 'Tiket saya');
      expect(find.textContaining('Embun Pagi'), findsOneWidget);
      await tapText(tester, 'Embun Pagi, Ekonomi');
      expect(find.text('Rani Prameswari'), findsOneWidget);

      // Deleting it frees the storage.
      await tester.tap(find.byTooltip('Hapus tiket'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Hapus');
      expect(find.text('Belum ada tiket'), findsOneWidget);
    },
  );

  testWidgets(
    'a seat lost to someone else can be replaced without starting over',
    (tester) async {
      await pumpApp(tester);
      await setNetwork(tester, 'Kursi keduluan');
      await openSeatMap(tester);
      final lost = (await tapFreeSeats(tester, 1)).single;
      await continueToPayment(tester);
      await tester.tap(payButton());
      await tester.pumpAndSettle();
      expect(find.text('Kursi keduluan'), findsOneWidget);

      await tapText(tester, 'Pilih kursi lain');
      expect(find.text('Ketuk satu kursi'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('^Kursi $lost,.*terisi\$')),
        findsOneWidget,
      );

      await tapFreeSeats(tester, 1);
      await tapText(tester, 'Isi data');
      // Passenger data is still there.
      expect(find.text('Rani Prameswari'), findsOneWidget);
      await tapText(tester, 'Lihat ringkasan');
      await tapText(tester, 'Pilih pembayaran');
      await tester.tap(payButton());
      await tester.pumpAndSettle();
      expect(find.text('Tiket siap'), findsOneWidget);
    },
  );
}
