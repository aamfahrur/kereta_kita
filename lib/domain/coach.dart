/// One coach, described entirely by data.
///
/// [layout] is a row seen from above. Each entry is a column letter, or `_`
/// for an aisle. Any number of columns and aisles is valid, which is why a new
/// travel class needs a new JSON entry and no new code.
class Coach {
  Coach({
    required this.name,
    required this.rows,
    required this.layout,
    this.booked = const {},
    this.missing = const {},
  });

  factory Coach.fromJson(Map<String, dynamic> json) {
    final coach = Coach(
      name: json['name'] as String,
      rows: json['rows'] as int,
      layout: (json['layout'] as List).cast<String>(),
      booked: (json['booked'] as List? ?? const []).cast<String>().toSet(),
      missing: (json['missing'] as List? ?? const []).cast<String>().toSet(),
    );
    final letters = coach.layout.where((c) => c != aisle).toList();
    if (coach.rows < 1 ||
        letters.isEmpty ||
        letters.toSet().length != letters.length) {
      throw FormatException('Invalid layout for coach ${coach.name}');
    }
    return coach;
  }

  static const aisle = '_';

  final String name;
  final int rows;
  final List<String> layout;

  /// Seats that exist but cannot be chosen.
  final Set<String> booked;

  /// Positions without a seat, such as next to a door.
  final Set<String> missing;

  Map<String, dynamic> toJson() => {
    'name': name,
    'rows': rows,
    'layout': layout,
    'booked': booked.toList(),
    'missing': missing.toList(),
  };

  late final List<String> seats = [
    for (var row = 1; row <= rows; row++)
      for (var column = 0; column < layout.length; column++)
        ?seatAt(row, column),
  ];

  late final int available = seats.where((s) => !booked.contains(s)).length;

  /// The seat at [row] (from 1) and [column] (from 0), or null for an aisle or
  /// an empty position.
  String? seatAt(int row, int column) {
    if (layout[column] == aisle) return null;
    final seat = '$row${layout[column]}';
    return missing.contains(seat) ? null : seat;
  }

  bool isWindow(int column) => column == 0 || column == layout.length - 1;

  bool isAisle(int column) =>
      (column > 0 && layout[column - 1] == aisle) ||
      (column < layout.length - 1 && layout[column + 1] == aisle);

  Coach withBooked(Iterable<String> more) => Coach(
    name: name,
    rows: rows,
    layout: layout,
    booked: {...booked, ...more},
    missing: missing,
  );
}
