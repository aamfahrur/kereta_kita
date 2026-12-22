import '../core/format.dart';
import 'schedule.dart';

enum SortOrder {
  earliest('Paling pagi'),
  cheapest('Termurah'),
  fastest('Tercepat');

  const SortOrder(this.label);
  final String label;
}

enum DayPart {
  earlyMorning('Dini hari', '00–06', 0, 6),
  morning('Pagi', '06–12', 6, 12),
  afternoon('Siang', '12–18', 12, 18),
  night('Malam', '18–24', 18, 24);

  const DayPart(this.label, this.range, this.start, this.end);
  final String label;
  final String range;
  final int start;
  final int end;
}

/// Sorting and filtering of search results. Empty sets and a null price mean
/// "no restriction".
class ResultsFilter {
  const ResultsFilter({
    this.sort = SortOrder.earliest,
    this.classes = const {},
    this.dayParts = const {},
    this.maxPrice,
  });

  final SortOrder sort;
  final Set<String> classes;
  final Set<DayPart> dayParts;
  final int? maxPrice;

  int get activeCount =>
      (classes.isEmpty ? 0 : 1) +
      (dayParts.isEmpty ? 0 : 1) +
      (maxPrice == null ? 0 : 1);

  ResultsFilter withSort(SortOrder sort) => ResultsFilter(
    sort: sort,
    classes: classes,
    dayParts: dayParts,
    maxPrice: maxPrice,
  );

  List<Schedule> apply(List<Schedule> schedules) {
    final result = schedules.where((s) {
      final hour = toWib(s.departure).hour;
      return (classes.isEmpty || classes.contains(s.trainClass)) &&
          (dayParts.isEmpty ||
              dayParts.any((p) => hour >= p.start && hour < p.end)) &&
          (maxPrice == null || s.price <= maxPrice!);
    }).toList();
    int byDeparture(Schedule a, Schedule b) {
      final order = a.departure.compareTo(b.departure);
      return order != 0 ? order : a.price.compareTo(b.price);
    }

    return result..sort((a, b) {
      final order = switch (sort) {
        SortOrder.earliest => 0,
        SortOrder.cheapest => a.price.compareTo(b.price),
        SortOrder.fastest => a.travelTime.compareTo(b.travelTime),
      };
      return order != 0 ? order : byDeparture(a, b);
    });
  }
}
