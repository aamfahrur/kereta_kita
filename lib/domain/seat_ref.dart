import 'package:flutter/foundation.dart';

/// A seat within a train, for example coach `EKS-1`, seat `4C`.
@immutable
class SeatRef {
  const SeatRef(this.coach, this.seat);

  factory SeatRef.fromJson(Map<String, dynamic> json) =>
      SeatRef(json['coach'] as String, json['seat'] as String);

  final String coach;
  final String seat;

  Map<String, dynamic> toJson() => {'coach': coach, 'seat': seat};

  @override
  bool operator ==(Object other) =>
      other is SeatRef && other.coach == coach && other.seat == seat;

  @override
  int get hashCode => Object.hash(coach, seat);

  @override
  String toString() => '$coach / $seat';
}
