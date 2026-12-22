/// Date, time and currency formatting in Indonesian.
///
/// Every station in the app lies in Western Indonesia Time (WIB, UTC+7).
/// Railway times are always shown in station time, never in the time zone of
/// the phone, so instants are shifted to WIB before their fields are read.
library;

const wibOffset = Duration(hours: 7);

const _days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
const _months = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', //
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

String _two(int value) => value.toString().padLeft(2, '0');

/// The wall clock in WIB. The result is flagged UTC only so that no further
/// conversion happens; read its fields, do not compare it with real instants.
DateTime toWib(DateTime instant) => instant.toUtc().add(wibOffset);

/// The calendar date in WIB, at midnight.
DateTime wibDate(DateTime instant) {
  final wib = toWib(instant);
  return DateTime.utc(wib.year, wib.month, wib.day);
}

/// The instant at which [date] reaches [minutes] past midnight in WIB.
DateTime wibInstant(DateTime date, int minutes) => DateTime.utc(
  date.year,
  date.month,
  date.day,
).add(Duration(minutes: minutes)).subtract(wibOffset);

String isoDate(DateTime date) =>
    '${date.year}-${_two(date.month)}-${_two(date.day)}';

/// ISO 8601 with an explicit `+07:00`, the shape a real API would send.
String isoWib(DateTime instant) {
  final t = toWib(instant);
  return '${isoDate(t)}T${_two(t.hour)}:${_two(t.minute)}:${_two(t.second)}+07:00';
}

String clockTime(DateTime instant) {
  final t = toWib(instant);
  return '${_two(t.hour)}:${_two(t.minute)}';
}

String dayName(DateTime date) => _days[date.weekday - 1];
String shortDay(DateTime date) => dayName(date).substring(0, 3);
String shortMonth(DateTime date) => _months[date.month - 1].substring(0, 3);

/// `Jumat, 15 Januari 2027`
String longDate(DateTime date) =>
    '${dayName(date)}, ${date.day} ${_months[date.month - 1]} ${date.year}';

/// `Jum, 15 Jan`
String mediumDate(DateTime date) =>
    '${shortDay(date)}, ${date.day} ${shortMonth(date)}';

/// `6j 20m`
String duration(Duration value) {
  final minutes = value.inMinutes % 60;
  return minutes == 0 ? '${value.inHours}j' : '${value.inHours}j ${minutes}m';
}

/// `6 jam 20 menit`, for screen readers.
String spokenDuration(Duration value) {
  final minutes = value.inMinutes % 60;
  return '${value.inHours} jam${minutes == 0 ? '' : ' $minutes menit'}';
}

/// `Rp450.000`
String rupiah(int amount) {
  final digits = amount.toString();
  final out = StringBuffer('Rp');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write('.');
    out.write(digits[i]);
  }
  return out.toString();
}
