import 'booking.dart';
import 'coach.dart';
import 'schedule.dart';

/// What the UI needs to know about trains. The app ships with an
/// implementation that reads bundled JSON; an HTTP one can replace it in
/// `providers.dart` without a change to any screen.
abstract interface class ScheduleRepository {
  Future<List<Station>> stations();

  /// Departures from [from] to [to] that leave on the WIB calendar [date].
  Future<List<Schedule>> search({
    required String from,
    required String to,
    required DateTime date,
  });

  /// The latest seat map. Fetched again on opening it, because the seats in a
  /// search result may be minutes old.
  Future<List<Coach>> seatMap(Schedule schedule);
}

abstract interface class BookingRepository {
  Future<List<Booking>> all();

  /// Throws `SeatTakenFailure` when a seat is no longer free.
  Future<Booking> book(BookingRequest request);

  Future<void> delete(String code);
}
