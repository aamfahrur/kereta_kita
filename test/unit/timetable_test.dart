import 'package:flutter_test/flutter_test.dart';
import 'package:kereta_kita/core/format.dart';
import 'package:kereta_kita/data/timetable.dart';
import 'package:kereta_kita/domain/coach.dart';
import 'package:kereta_kita/domain/schedule.dart';

import '../support.dart';

void main() {
  test('has trains on any date, however far ahead', () {
    for (final date in [
      DateTime.utc(2027, 1, 15),
      DateTime.utc(2028, 2, 29),
      DateTime.utc(2041, 12, 31),
    ]) {
      final schedules = bundledSchedules(date: date);
      expect(schedules, isNotEmpty);
      for (final s in schedules) {
        expect(wibDate(s.departure), date, reason: s.id);
        expect(s.arrival.isAfter(s.departure), isTrue, reason: s.id);
      }
    }
  });

  test('sends times as ISO 8601 in WIB, like an API would', () {
    final json = bundledTimetable()
        .search(from: 'GMR', to: 'YK', date: testDate)
        .firstWhere((s) => s['number'] == 'KK-101');
    expect(json['departure'], '2027-01-15T08:00:00+07:00');
    expect(json['arrival'], '2027-01-15T14:20:00+07:00');
  });

  test(
    'a train boarded after midnight belongs to the run of the day before',
    () {
      // KK-131 leaves Jakarta at 20:45 and reaches Yogyakarta at 03:25.
      final onward = bundledSchedules(
        from: 'YK',
        to: 'ML',
      ).firstWhere((s) => s.number == 'KK-131');
      expect(isoWib(onward.departure), '2027-01-15T03:25:00+07:00');

      final start = bundledSchedules(
        from: 'GMR',
        to: 'CN',
        date: DateTime.utc(2027, 1, 14),
      ).firstWhere((s) => s.number == 'KK-131');
      expect(onward.runId, start.runId);
      expect(onward.coaches.first.booked, start.coaches.first.booked);
    },
  );

  test('only sells trips in the direction of travel', () {
    final there = bundledSchedules().map((s) => s.number).toSet();
    final back = bundledSchedules(from: 'YK', to: 'GMR').map((s) => s.number);
    expect(there.intersection(back.toSet()), isEmpty);
    expect(bundledSchedules(from: 'BD', to: 'SMT'), isEmpty);
  });

  test('fills seats the same way every time, but differently per date', () {
    Set<String> booked(DateTime date) =>
        bundledSchedules(date: date).first.coaches[1].booked;
    expect(booked(testDate), booked(testDate));
    expect(booked(testDate), isNot(booked(DateTime.utc(2027, 1, 16))));
  });

  test('stableFraction is spread evenly', () {
    final buckets = List.filled(4, 0);
    for (var i = 0; i < 4000; i++) {
      buckets[(stableFraction('KK-101|2027-01-15|EKS-1|${i}A') * 4).floor()]++;
    }
    for (final count in buckets) {
      expect(count, inInclusiveRange(850, 1150));
    }
  });

  test('every bundled train is valid', () {
    final stations = {
      for (final s in readAsset('stations')['stations'] as List)
        (s as Map)['code'],
    };
    for (final train in readAsset('timetable')['trains'] as List) {
      final stops = (train as Map)['stops'] as List;
      for (var i = 0; i < stops.length; i++) {
        expect(stations, contains(stops[i]['station']));
        if (i == 0) continue;
        expect(stops[i]['minute'], greaterThan(stops[i - 1]['minute'] as int));
        expect(stops[i]['fare'], greaterThan(stops[i - 1]['fare'] as int));
      }
      for (final cls in train['classes'] as List) {
        final names = <String>{};
        for (final json in (cls as Map)['coaches'] as List) {
          final coach = Coach.fromJson(json as Map<String, dynamic>);
          expect(names.add(coach.name), isTrue, reason: 'duplicate coach');
          expect(coach.seats, containsAll(coach.booked));
        }
      }
    }
  });

  test('a schedule survives a round trip through JSON', () {
    final original = bundledSchedules().first;
    final copy = Schedule.fromJson(original.toJson());
    expect(copy.toJson(), original.toJson());
    expect(copy.departure.isAtSameMomentAs(original.departure), isTrue);
  });
}
