import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';

void main() {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Roboto',
    ], await rootBundle.loadString('assets/fonts/LICENSE.txt'));
  });
  runApp(
    const ProviderScope(
      // Riverpod 3 retries failed providers on its own. Here the user decides,
      // with a "Coba lagi" button.
      retry: noRetry,
      child: KeretaKitaApp(),
    ),
  );
}

Duration? noRetry(int retryCount, Object error) => null;
