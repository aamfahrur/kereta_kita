import 'booking.dart';
import 'schedule.dart';
import 'seat_ref.dart';

/// The booking being put together. Immutable: every change returns a new
/// draft, so the seat rules can be tested without a widget or a provider.
class BookingDraft {
  BookingDraft({required this.schedule, required int passengerCount})
    : seats = List.filled(passengerCount, null),
      passengers = const [],
      active = 0;

  const BookingDraft._(this.schedule, this.seats, this.passengers, this.active);

  final Schedule schedule;

  /// One slot per passenger, in passenger order.
  final List<SeatRef?> seats;
  final List<Passenger> passengers;

  /// The passenger who gets the next tapped seat.
  final int active;

  int get passengerCount => seats.length;
  bool get seatsComplete => !seats.contains(null);
  int get total => schedule.price * passengerCount;

  /// Index of the passenger holding [seat], or -1.
  int holderOf(SeatRef seat) => seats.indexOf(seat);

  /// Tapping a held seat gives it up. Tapping a free one gives it to the
  /// active passenger, then moves on to the next passenger without a seat.
  BookingDraft tapSeat(SeatRef seat) {
    final next = [...seats];
    final holder = holderOf(seat);
    if (holder >= 0) {
      next[holder] = null;
      return BookingDraft._(schedule, next, passengers, holder);
    }
    next[active] = seat;
    final empty = next.indexOf(null);
    return BookingDraft._(
      schedule,
      next,
      passengers,
      empty >= 0 ? empty : active,
    );
  }

  BookingDraft activate(int passenger) =>
      BookingDraft._(schedule, seats, passengers, passenger);

  /// Gives up every seat in [taken], for example after losing one to
  /// another customer.
  BookingDraft release(Iterable<SeatRef> taken) {
    final next = [for (final s in seats) taken.contains(s) ? null : s];
    final empty = next.indexOf(null);
    return BookingDraft._(
      schedule,
      next,
      passengers,
      empty >= 0 ? empty : active,
    );
  }

  BookingDraft withPassengers(List<Passenger> passengers) =>
      BookingDraft._(schedule, seats, passengers, active);
}
