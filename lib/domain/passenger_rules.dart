/// Validation of passenger data. Returns a message, or null when valid.
library;

String? validateName(String? value) {
  final name = (value ?? '').trim();
  if (name.isEmpty) return 'Isi nama sesuai kartu identitas';
  if (name.length < 3) return 'Nama terlalu pendek, minimal 3 huruf';
  if (!RegExp(r"^[\p{L} .'\-]+$", unicode: true).hasMatch(name)) {
    return 'Nama hanya boleh berisi huruf';
  }
  return null;
}

/// [others] are the numbers entered for the other passengers.
String? validateIdentity(String? value, {Iterable<String> others = const []}) {
  final number = (value ?? '').trim();
  if (number.isEmpty) return 'Isi nomor identitas';
  if (!RegExp(r'^\d{16}$').hasMatch(number)) {
    return 'Nomor identitas harus 16 angka';
  }
  if (others.contains(number)) return 'Nomor ini sudah dipakai penumpang lain';
  return null;
}
