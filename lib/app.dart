import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme.dart';
import 'features/home_shell.dart';
import 'providers.dart';

class KeretaKitaApp extends ConsumerWidget {
  const KeretaKitaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp(
    title: 'Kereta Kita',
    debugShowCheckedModeBanner: false,
    theme: railTheme(Brightness.light),
    darkTheme: railTheme(Brightness.dark),
    themeMode: ref.watch(themeModeProvider),
    locale: const Locale('id'),
    supportedLocales: const [Locale('id')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: const HomeShell(),
  );
}
