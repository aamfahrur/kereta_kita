import '../domain/failures.dart';

/// Conditions that can be switched on from the settings sheet, so loading,
/// error and conflict states can be seen on demand instead of at random.
enum NetworkMode {
  normal('Normal', 'Jeda singkat seperti jaringan biasa'),
  slow('Lambat', 'Jeda panjang, untuk melihat tampilan memuat'),
  offline('Gagal', 'Setiap permintaan gagal, untuk melihat tampilan error'),
  seatRace(
    'Kursi keduluan',
    'Satu kursi diambil orang lain saat Anda membayar',
  );

  const NetworkMode(this.label, this.description);
  final String label;
  final String description;
}

class SimulatedNetwork {
  SimulatedNetwork(this._mode);

  final NetworkMode Function() _mode;

  NetworkMode get mode => _mode();

  /// Waits like a request would, and fails when the mode says so.
  Future<void> request() async {
    final current = mode;
    await Future<void>.delayed(switch (current) {
      NetworkMode.slow => const Duration(milliseconds: 2800),
      _ => const Duration(milliseconds: 650),
    });
    if (current == NetworkMode.offline) throw const ConnectionFailure();
  }
}
