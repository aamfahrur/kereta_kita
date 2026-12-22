import '../core/format.dart';

/// Turns the date-free timetable into dated schedules.
///
/// A JSON file with fixed dates would be empty a day after its last date. The
/// bundled file therefore only knows "leaves at 08:00, stops 160 minutes
/// later", and this class fills in the requested date. Its output is JSON in
/// the shape of an API response, so the models parse the same format whether
/// the data comes from here or from a server.
class Timetable {
  Timetable({required List<dynamic> trains, required List<dynamic> stations})
    : _trains = trains.cast<Map<String, dynamic>>(),
      _stations = {
        for (final s in stations.cast<Map<String, dynamic>>())
          s['code'] as String: s,
      };

  final List<Map<String, dynamic>> _trains;
  final Map<String, Map<String, dynamic>> _stations;

  List<Map<String, dynamic>> search({
    required String from,
    required String to,
    required DateTime date,
  }) {
    final result = <Map<String, dynamic>>[];
    for (final train in _trains) {
      final stops = (train['stops'] as List).cast<Map<String, dynamic>>();
      final start = stops.indexWhere((s) => s['station'] == from);
      final end = stops.indexWhere((s) => s['station'] == to);
      if (start < 0 || end <= start) continue;

      final boarding =
          _minutes(train['departure'] as String) +
          (stops[start]['minute'] as int);
      final alighting =
          _minutes(train['departure'] as String) +
          (stops[end]['minute'] as int);
      // A night train that reaches this station after midnight left its first
      // station the day before. Its seats belong to that earlier run.
      final runDate = date.subtract(Duration(days: boarding ~/ 1440));

      for (final cls
          in (train['classes'] as List).cast<Map<String, dynamic>>()) {
        final number = train['number'] as String;
        final name = cls['class'] as String;
        final runId = '$number|${isoDate(runDate)}|$name';
        final fare =
            (stops[end]['fare'] as int) - (stops[start]['fare'] as int);
        result.add({
          'id': '$runId|$from-$to',
          'runId': runId,
          'number': number,
          'train': train['train'],
          'class': name,
          'from': _stations[from],
          'to': _stations[to],
          'departure': isoWib(wibInstant(runDate, boarding)),
          'arrival': isoWib(wibInstant(runDate, alighting)),
          'price': _roundFare(fare * (cls['fareRate'] as num)),
          'coaches': [
            for (final c
                in (cls['coaches'] as List).cast<Map<String, dynamic>>())
              _fill(c, runId, (cls['occupancy'] as num).toDouble()),
          ],
        });
      }
    }
    return result;
  }

  static int _minutes(String clock) {
    final parts = clock.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  /// To the nearest Rp5.000, with a floor for very short trips.
  static int _roundFare(num fare) {
    final rounded = (fare / 5000).round() * 5000;
    return rounded < 35000 ? 35000 : rounded;
  }

  /// Adds other customers. The choice looks random but depends only on the
  /// train, date and seat, so a seat map stays the same each time it opens.
  static Map<String, dynamic> _fill(
    Map<String, dynamic> coach,
    String runId,
    double occupancy,
  ) {
    final layout = (coach['layout'] as List).cast<String>();
    return {
      ...coach,
      'booked': {
        ...(coach['booked'] as List).cast<String>(),
        for (var row = 1; row <= (coach['rows'] as int); row++)
          for (final column in layout)
            if (column != '_' &&
                stableFraction('$runId|${coach['name']}|$row$column') <
                    occupancy)
              '$row$column',
      }.toList(),
    };
  }
}

/// A well spread number from 0 up to 1 for [text], the same on every run and
/// platform. `String.hashCode` and `Random` do not promise that.
double stableFraction(String text) {
  const mask = 0x7fffffff;
  var hash = 17;
  for (final unit in text.codeUnits) {
    hash = (hash * 31 + unit) & mask;
  }
  for (var i = 0; i < 3; i++) {
    hash = ((hash ^ (hash >> 15)) * 0x5bd1) & mask;
  }
  return (hash ^ (hash >> 15)) / (mask + 1);
}
