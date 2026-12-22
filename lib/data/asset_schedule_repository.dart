import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/coach.dart';
import '../domain/repositories.dart';
import '../domain/schedule.dart';
import 'simulated_network.dart';
import 'timetable.dart';

/// [ScheduleRepository] on top of the JSON in `assets/data`.
class AssetScheduleRepository implements ScheduleRepository {
  AssetScheduleRepository({
    required AssetBundle bundle,
    required SimulatedNetwork network,
    required DateTime Function() clock,
    required Future<Map<String, Set<String>>> Function(String runId) takenSeats,
  }) : _bundle = bundle,
       _network = network,
       _clock = clock,
       _takenSeats = takenSeats;

  final AssetBundle _bundle;
  final SimulatedNetwork _network;
  final DateTime Function() _clock;

  /// Seats sold through this app, by coach.
  final Future<Map<String, Set<String>>> Function(String runId) _takenSeats;

  late final Future<List<dynamic>> _stations = _load('stations');
  late final Future<Timetable> _timetable = () async {
    return Timetable(trains: await _load('trains'), stations: await _stations);
  }();

  Future<List<dynamic>> _load(String key) async {
    final file = key == 'trains' ? 'timetable' : key;
    final bytes = await _bundle.load('assets/data/$file.json');
    final json = jsonDecode(utf8.decode(Uint8List.sublistView(bytes)));
    return (json as Map<String, dynamic>)[key] as List<dynamic>;
  }

  @override
  Future<List<Station>> stations() async {
    await _network.request();
    return [
      for (final s in await _stations)
        Station.fromJson(s as Map<String, dynamic>),
    ];
  }

  @override
  Future<List<Schedule>> search({
    required String from,
    required String to,
    required DateTime date,
  }) async {
    await _network.request();
    final now = _clock();
    final schedules = (await _timetable)
        .search(from: from, to: to, date: date)
        .map(Schedule.fromJson)
        .where((s) => s.departure.isAfter(now));
    return [
      for (final s in schedules)
        s.withCoaches(_overlay(s.coaches, await _takenSeats(s.runId))),
    ];
  }

  @override
  Future<List<Coach>> seatMap(Schedule schedule) async {
    await _network.request();
    return _overlay(schedule.coaches, await _takenSeats(schedule.runId));
  }

  static List<Coach> _overlay(
    List<Coach> coaches,
    Map<String, Set<String>> taken,
  ) => [for (final c in coaches) c.withBooked(taken[c.name] ?? const {})];
}
