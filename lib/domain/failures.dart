import 'seat_ref.dart';

/// Errors the UI knows how to explain. Anything else is a bug.
sealed class AppFailure implements Exception {
  const AppFailure();
}

class ConnectionFailure extends AppFailure {
  const ConnectionFailure();
}

/// Someone else took the seat between opening the seat map and paying.
class SeatTakenFailure extends AppFailure {
  const SeatTakenFailure(this.seats);
  final List<SeatRef> seats;
}
