import 'coach.dart';

class Station {
  const Station({required this.code, required this.name, required this.city});

  factory Station.fromJson(Map<String, dynamic> json) => Station(
    code: json['code'] as String,
    name: json['name'] as String,
    city: json['city'] as String,
  );

  final String code;
  final String name;
  final String city;

  Map<String, dynamic> toJson() => {'code': code, 'name': name, 'city': city};

  @override
  bool operator ==(Object other) => other is Station && other.code == code;

  @override
  int get hashCode => code.hashCode;
}

/// One bookable departure: a train, on a date, in one class.
class Schedule {
  const Schedule({
    required this.id,
    required this.runId,
    required this.number,
    required this.train,
    required this.trainClass,
    required this.from,
    required this.to,
    required this.departure,
    required this.arrival,
    required this.price,
    required this.coaches,
  });

  factory Schedule.fromJson(Map<String, dynamic> json) => Schedule(
    id: json['id'] as String,
    runId: json['runId'] as String,
    number: json['number'] as String,
    train: json['train'] as String,
    trainClass: json['class'] as String,
    from: Station.fromJson(json['from'] as Map<String, dynamic>),
    to: Station.fromJson(json['to'] as Map<String, dynamic>),
    departure: DateTime.parse(json['departure'] as String),
    arrival: DateTime.parse(json['arrival'] as String),
    price: json['price'] as int,
    coaches: [
      for (final coach in json['coaches'] as List? ?? const [])
        Coach.fromJson(coach as Map<String, dynamic>),
    ],
  );

  final String id;

  /// Identifies the physical train on its day of departure. Two schedules on
  /// different parts of the route share it, and therefore share seats.
  final String runId;
  final String number;
  final String train;
  final String trainClass;
  final Station from;
  final Station to;
  final DateTime departure;
  final DateTime arrival;
  final int price;
  final List<Coach> coaches;

  Duration get travelTime => arrival.difference(departure);
  int get available => coaches.fold(0, (sum, c) => sum + c.available);

  Map<String, dynamic> toJson() => {
    'id': id,
    'runId': runId,
    'number': number,
    'train': train,
    'class': trainClass,
    'from': from.toJson(),
    'to': to.toJson(),
    'departure': departure.toUtc().toIso8601String(),
    'arrival': arrival.toUtc().toIso8601String(),
    'price': price,
    'coaches': [for (final coach in coaches) coach.toJson()],
  };

  Schedule withCoaches(List<Coach> coaches) => Schedule(
    id: id,
    runId: runId,
    number: number,
    train: train,
    trainClass: trainClass,
    from: from,
    to: to,
    departure: departure,
    arrival: arrival,
    price: price,
    coaches: coaches,
  );
}
