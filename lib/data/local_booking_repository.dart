import 'dart:convert';
import 'dart:math';

import '../domain/booking.dart';
import '../domain/failures.dart';
import '../domain/repositories.dart';
import '../domain/seat_ref.dart';
import 'key_value_store.dart';
import 'simulated_network.dart';

/// [BookingRepository] that keeps tickets on the device.
class LocalBookingRepository implements BookingRepository {
  LocalBookingRepository({
    required KeyValueStore store,
    required SimulatedNetwork network,
    required DateTime Function() clock,
    Random? random,
  }) : _store = store,
       _network = network,
       _clock = clock,
       _random = random ?? Random();

  static const storageKey = 'bookings_v1';

  final KeyValueStore _store;
  final SimulatedNetwork _network;
  final DateTime Function() _clock;
  final Random _random;

  /// Seats lost to the imaginary other customer of [NetworkMode.seatRace].
  final Map<String, SeatRef> _lost = {};

  /// Reading local tickets needs no network: they must open offline.
  @override
  Future<List<Booking>> all() async {
    final raw = await _store.read(storageKey);
    if (raw == null) return [];
    return [
      for (final json in jsonDecode(raw) as List)
        Booking.fromJson(json as Map<String, dynamic>),
    ]..sort((a, b) => a.schedule.departure.compareTo(b.schedule.departure));
  }

  Future<Map<String, Set<String>>> takenSeats(String runId) async {
    final taken = <String, Set<String>>{};
    void add(SeatRef s) => taken.putIfAbsent(s.coach, () => {}).add(s.seat);
    for (final booking in await all()) {
      if (booking.schedule.runId != runId) continue;
      for (final pass in booking.passes) {
        add(pass.seat);
      }
    }
    final lost = _lost[runId];
    if (lost != null) add(lost);
    return taken;
  }

  @override
  Future<Booking> book(BookingRequest request) async {
    await _network.request();
    final runId = request.schedule.runId;
    if (_network.mode == NetworkMode.seatRace) {
      _lost.putIfAbsent(runId, () => request.seats.first);
    }

    final taken = await takenSeats(runId);
    final conflicts = [
      for (final s in request.seats)
        if (taken[s.coach]?.contains(s.seat) ?? false) s,
    ];
    if (conflicts.isNotEmpty) throw SeatTakenFailure(conflicts);

    final existing = await all();
    final booking = Booking(
      code: _newCode({for (final b in existing) b.code}),
      bookedAt: _clock(),
      schedule: request.schedule.withCoaches(const []),
      passes: [
        for (var i = 0; i < request.passengers.length; i++)
          BoardingPass(
            name: request.passengers[i].name,
            maskedIdentity: request.passengers[i].maskedIdentity,
            seat: request.seats[i],
          ),
      ],
      total: request.total,
      paymentMethod: request.paymentMethod,
    );
    await _save([...existing, booking]);
    return booking;
  }

  @override
  Future<void> delete(String code) async =>
      _save((await all()).where((b) => b.code != code).toList());

  Future<void> _save(List<Booking> bookings) => _store.write(
    storageKey,
    jsonEncode([for (final b in bookings) b.toJson()]),
  );

  String _newCode(Set<String> used) {
    // No I, O, 0 or 1: they are easy to misread.
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    while (true) {
      final code = [
        for (var i = 0; i < 6; i++) alphabet[_random.nextInt(alphabet.length)],
      ].join();
      if (!used.contains(code)) return code;
    }
  }
}
