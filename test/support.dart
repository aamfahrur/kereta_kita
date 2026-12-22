import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kereta_kita/app.dart';
import 'package:kereta_kita/data/key_value_store.dart';
import 'package:kereta_kita/data/timetable.dart';
import 'package:kereta_kita/domain/schedule.dart';
import 'package:kereta_kita/main.dart';
import 'package:kereta_kita/providers.dart';

/// Sunday 10 January 2027, 09:00 WIB.
final testNow = DateTime.parse('2027-01-10T09:00:00+07:00');
final testDate = DateTime.utc(2027, 1, 15);

Map<String, dynamic> readAsset(String name) =>
    jsonDecode(File('assets/data/$name.json').readAsStringSync())
        as Map<String, dynamic>;

Timetable bundledTimetable() => Timetable(
  trains: readAsset('timetable')['trains'] as List,
  stations: readAsset('stations')['stations'] as List,
);

List<Schedule> bundledSchedules({
  String from = 'GMR',
  String to = 'YK',
  DateTime? date,
}) => bundledTimetable()
    .search(from: from, to: to, date: date ?? testDate)
    .map(Schedule.fromJson)
    .toList();

/// Starts the real app with a fixed clock and in-memory storage. Pass the same
/// [store] twice to act out closing and reopening the app.
Future<MemoryStore> pumpApp(
  WidgetTester tester, {
  MemoryStore? store,
  Size size = const Size(400, 860),
  double textScale = 1,
  Brightness brightness = Brightness.light,
}) async {
  final memory = store ?? MemoryStore();
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      retry: noRetry,
      overrides: [
        clockProvider.overrideWithValue(() => testNow),
        keyValueStoreProvider.overrideWithValue(memory),
      ],
      child: const KeretaKitaApp(),
    ),
  );
  await tester.pumpAndSettle();
  return memory;
}

/// Taps the first [count] seats a screen reader would call available.
Future<List<String>> tapFreeSeats(WidgetTester tester, int count) async {
  final names = <String>[];
  for (var i = 0; i < count; i++) {
    final seat = find.bySemanticsLabel(RegExp(r'^Kursi .*tersedia$')).first;
    await tester.ensureVisible(seat);
    await tester.pumpAndSettle();
    names.add(tester.getSemantics(seat).label.split(',').first.substring(6));
    await tester.tap(seat);
    await tester.pumpAndSettle();
  }
  return names;
}

/// `tester.pageBack` looks for the English tooltip.
Future<void> goBack(WidgetTester tester) async {
  await tester.tap(find.byType(BackButton));
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).first);
  await tester.pumpAndSettle();
}
