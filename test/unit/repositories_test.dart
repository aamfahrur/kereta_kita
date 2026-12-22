import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kereta_kita/data/asset_schedule_repository.dart';
import 'package:kereta_kita/data/key_value_store.dart';
import 'package:kereta_kita/data/local_booking_repository.dart';
import 'package:kereta_kita/data/simulated_network.dart';
import 'package:kereta_kita/domain/booking.dart';
import 'package:kereta_kita/domain/failures.dart';
import 'package:kereta_kita/domain/schedule.dart';
import 'package:kereta_kita/domain/seat_ref.dart';

import '../support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late NetworkMode mode;
  late DateTime now;
  late MemoryStore store;
  late LocalBookingRepository bookings;
  late AssetScheduleRepository schedules;

  setUp(() {
    mode = NetworkMode.normal;
    now = testNow;
    store = MemoryStore();
    final network = SimulatedNetwork(() => mode);
    bookings = LocalBookingRepository(
      store: store,
      network: network,
      clock: () => now,
    );
    schedules = AssetScheduleRepository(
      bundle: rootBundle,
      network: network,
      clock: () => now,
      takenSeats: bookings.takenSeats,
    );
  });

  BookingRequest request(Schedule schedule, String seat) => BookingRequest(
    schedule: schedule,
    passengers: const [
      Passenger(name: 'Rani Prameswari', identity: '0000000000000001'),
    ],
    seats: [SeatRef(schedule.coaches.first.name, seat)],
    paymentMethod: 'Dompet Contoh',
  );

  String freeSeat(Schedule s) => s.coaches.first.seats.firstWhere(
    (x) => !s.coaches.first.booked.contains(x),
  );

  test('hides trains that have already left', () async {
    now = DateTime.parse('2027-01-15T12:00:00+07:00');
    final today = await schedules.search(from: 'GMR', to: 'YK', date: testDate);
    expect(today, isNotEmpty);
    expect(today.every((s) => s.departure.isAfter(now)), isTrue);
    expect(today.length, lessThan(bundledSchedules().length));
  });

  test('a booked seat is taken on every part of the same run', () async {
    final trip = (await schedules.search(
      from: 'GMR',
      to: 'YK',
      date: testDate,
    )).first;
    final seat = freeSeat(trip);
    await bookings.book(request(trip, seat));

    expect((await schedules.seatMap(trip)).first.booked, contains(seat));
    final other = (await schedules.search(
      from: 'GMR',
      to: 'CN',
      date: testDate,
    )).firstWhere((s) => s.runId == trip.runId);
    expect(other.coaches.first.booked, contains(seat));

    await expectLater(
      bookings.book(request(trip, seat)),
      throwsA(isA<SeatTakenFailure>()),
    );
    expect(await bookings.all(), hasLength(1));
  });

  test('tickets survive a restart, without the full identity number', () async {
    final trip = bundledSchedules().first;
    final saved = await bookings.book(request(trip, freeSeat(trip)));

    final reopened = LocalBookingRepository(
      store: store,
      network: SimulatedNetwork(() => NetworkMode.offline),
      clock: () => now,
    );
    final loaded = (await reopened.all()).single;
    expect(loaded.toJson(), saved.toJson());
    expect(store.values.values.join(), isNot(contains('0000000000000001')));

    await reopened.delete(saved.code);
    expect(await reopened.all(), isEmpty);
  });

  test('offline, nothing is booked', () async {
    mode = NetworkMode.offline;
    final trip = bundledSchedules().first;
    await expectLater(
      bookings.book(request(trip, freeSeat(trip))),
      throwsA(isA<ConnectionFailure>()),
    );
    await expectLater(schedules.stations(), throwsA(isA<ConnectionFailure>()));
    expect(await bookings.all(), isEmpty);
  });

  test('losing the race costs one seat, once', () async {
    mode = NetworkMode.seatRace;
    final trip = bundledSchedules().first;
    final seat = freeSeat(trip);
    await expectLater(
      bookings.book(request(trip, seat)),
      throwsA(
        isA<SeatTakenFailure>().having(
          (f) => f.seats.single.seat,
          'seat',
          seat,
        ),
      ),
    );
    final map = await schedules.seatMap(trip);
    expect(map.first.booked, contains(seat));
    final next = freeSeat(trip.withCoaches(map));
    expect((await bookings.book(request(trip, next))).passes, hasLength(1));
  });
}
