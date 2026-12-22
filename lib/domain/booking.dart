import 'schedule.dart';
import 'seat_ref.dart';

class Passenger {
  const Passenger({required this.name, required this.identity});

  final String name;

  /// Sixteen digits. Kept in memory only; tickets store [maskedIdentity].
  final String identity;

  String get maskedIdentity =>
      '•••• •••• •••• ${identity.substring(identity.length - 4)}';
}

class BookingRequest {
  const BookingRequest({
    required this.schedule,
    required this.passengers,
    required this.seats,
    required this.paymentMethod,
  }) : assert(passengers.length == seats.length);

  final Schedule schedule;
  final List<Passenger> passengers;
  final List<SeatRef> seats;
  final String paymentMethod;

  int get total => schedule.price * passengers.length;
}

/// The part of a booking that belongs to one passenger.
class BoardingPass {
  const BoardingPass({
    required this.name,
    required this.maskedIdentity,
    required this.seat,
  });

  factory BoardingPass.fromJson(Map<String, dynamic> json) => BoardingPass(
    name: json['name'] as String,
    maskedIdentity: json['identity'] as String,
    seat: SeatRef.fromJson(json['seat'] as Map<String, dynamic>),
  );

  final String name;
  final String maskedIdentity;
  final SeatRef seat;

  Map<String, dynamic> toJson() => {
    'name': name,
    'identity': maskedIdentity,
    'seat': seat.toJson(),
  };
}

class Booking {
  const Booking({
    required this.code,
    required this.bookedAt,
    required this.schedule,
    required this.passes,
    required this.total,
    required this.paymentMethod,
  });

  factory Booking.fromJson(Map<String, dynamic> json) => Booking(
    code: json['code'] as String,
    bookedAt: DateTime.parse(json['bookedAt'] as String),
    schedule: Schedule.fromJson(json['schedule'] as Map<String, dynamic>),
    passes: [
      for (final pass in json['passes'] as List)
        BoardingPass.fromJson(pass as Map<String, dynamic>),
    ],
    total: json['total'] as int,
    paymentMethod: json['paymentMethod'] as String,
  );

  final String code;
  final DateTime bookedAt;

  /// Without its coaches: a ticket does not need the seat map.
  final Schedule schedule;
  final List<BoardingPass> passes;
  final int total;
  final String paymentMethod;

  Map<String, dynamic> toJson() => {
    'code': code,
    'bookedAt': bookedAt.toUtc().toIso8601String(),
    'schedule': schedule.toJson(),
    'passes': [for (final pass in passes) pass.toJson()],
    'total': total,
    'paymentMethod': paymentMethod,
  };
}
