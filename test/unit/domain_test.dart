import 'package:flutter_test/flutter_test.dart';
import 'package:kereta_kita/core/format.dart';
import 'package:kereta_kita/domain/booking_draft.dart';
import 'package:kereta_kita/domain/coach.dart';
import 'package:kereta_kita/domain/passenger_rules.dart';
import 'package:kereta_kita/domain/results_filter.dart';
import 'package:kereta_kita/domain/seat_ref.dart';

import '../support.dart';

void main() {
  group('Coach', () {
    final coach = Coach.fromJson({
      'name': 'X-1',
      'rows': 2,
      'layout': ['A', '_', 'B', 'C', 'D', '_', 'E'],
      'booked': ['1A'],
      'missing': ['2E'],
    });

    test('derives its seats from the layout', () {
      expect(coach.seats, [
        '1A', '1B', '1C', '1D', '1E', '2A', '2B', '2C', '2D', //
      ]);
      expect(coach.available, 8);
      expect(coach.seatAt(1, 1), isNull, reason: 'aisle');
      expect(coach.seatAt(2, 6), isNull, reason: 'missing');
    });

    test('knows windows and aisles', () {
      expect((coach.isWindow(0), coach.isAisle(0)), (true, true));
      expect((coach.isWindow(3), coach.isAisle(3)), (false, false));
      expect((coach.isWindow(4), coach.isAisle(4)), (false, true));
    });

    test('rejects a layout that cannot be drawn', () {
      for (final layout in [
        ['_'],
        ['A', '_', 'A'],
      ]) {
        expect(
          () => Coach.fromJson({'name': 'X', 'rows': 1, 'layout': layout}),
          throwsFormatException,
        );
      }
    });
  });

  group('BookingDraft', () {
    const a = SeatRef('E-1', '1A'), b = SeatRef('E-1', '1B');
    const c = SeatRef('E-2', '1A');
    BookingDraft draft(int count) =>
        BookingDraft(schedule: bundledSchedules().first, passengerCount: count);

    test('gives seats to passengers in turn', () {
      final d = draft(2).tapSeat(a);
      expect(d.seats, [a, null]);
      expect(d.active, 1);
      expect(d.seatsComplete, isFalse);
      expect(d.tapSeat(b).seatsComplete, isTrue);
    });

    test('a single passenger moves by tapping another seat', () {
      expect(draft(1).tapSeat(a).tapSeat(b).seats, [b]);
    });

    test('tapping a held seat gives it up and makes its holder active', () {
      final d = draft(2).tapSeat(a).tapSeat(b).tapSeat(a);
      expect(d.seats, [null, b]);
      expect(d.active, 0);
    });

    test('moves the active passenger when all seats are chosen', () {
      expect(draft(2).tapSeat(a).tapSeat(b).activate(0).tapSeat(c).seats, [
        c,
        b,
      ]);
    });

    test('the same seat number in another coach is another seat', () {
      expect(draft(2).tapSeat(a).tapSeat(c).seats, [a, c]);
    });

    test('releases only the seats that were lost', () {
      final d = draft(2).tapSeat(a).tapSeat(b).release([b]);
      expect(d.seats, [a, null]);
      expect(d.active, 1);
    });

    test('charges per passenger', () {
      final d = draft(3);
      expect(d.total, d.schedule.price * 3);
    });
  });

  group('ResultsFilter', () {
    final all = bundledSchedules();

    test('sorts by time, price and duration', () {
      final times = const ResultsFilter().apply(all).map((s) => s.departure);
      expect(times.toList(), [...times]..sort());
      final prices = const ResultsFilter(
        sort: SortOrder.cheapest,
      ).apply(all).map((s) => s.price);
      expect(prices.toList(), [...prices]..sort());
      final lengths = const ResultsFilter(
        sort: SortOrder.fastest,
      ).apply(all).map((s) => s.travelTime);
      expect(lengths.toList(), [...lengths]..sort());
    });

    test('combines class, time and price', () {
      const filter = ResultsFilter(
        classes: {'Ekonomi', 'Bisnis'},
        dayParts: {DayPart.morning},
        maxPrice: 300000,
      );
      final result = filter.apply(all);
      expect(filter.activeCount, 3);
      expect(result, isNotEmpty);
      expect(result.length, lessThan(all.length));
      for (final s in result) {
        expect(s.trainClass, isIn(['Ekonomi', 'Bisnis']));
        expect(toWib(s.departure).hour, inInclusiveRange(6, 11));
        expect(s.price, lessThanOrEqualTo(300000));
      }
    });
  });

  test('passenger rules', () {
    expect(validateName(' '), isNotNull);
    expect(validateName('Al'), isNotNull);
    expect(validateName('R4ni'), isNotNull);
    expect(validateName("Rani D'Prameswari"), isNull);
    expect(validateIdentity('123'), isNotNull);
    expect(validateIdentity('0000000000000001'), isNull);
    expect(
      validateIdentity('0000000000000001', others: ['0000000000000001']),
      isNotNull,
    );
  });

  test('formats in Indonesian and in WIB', () {
    final instant = DateTime.parse('2027-01-14T18:05:00Z');
    expect(clockTime(instant), '01:05');
    expect(wibDate(instant), DateTime.utc(2027, 1, 15));
    expect(longDate(DateTime.utc(2027, 1, 15)), 'Jumat, 15 Januari 2027');
    expect(duration(const Duration(minutes: 380)), '6j 20m');
    expect(duration(const Duration(hours: 6)), '6j');
    expect(rupiah(0), 'Rp0');
    expect(rupiah(450000), 'Rp450.000');
    expect(rupiah(1250000), 'Rp1.250.000');
  });
}
