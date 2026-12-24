/// Helper parsing JSON aman untuk payload API.
///
/// Backend Prisma/Decimal sering mengirim angka sebagai String ("50000.00").
/// Jangan pakai parseFormattedNumber untuk JSON API (titik desimal bisa
/// dianggap pemisah ribuan).
library;

double parseJsonDouble(dynamic value, {double fallback = 0}) {
  if (value == null) return fallback;
  if (value is num) return value.toDouble();
  if (value is String) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return fallback;
    return double.tryParse(trimmed) ?? fallback;
  }
  return fallback;
}

int parseJsonInt(dynamic value, {int fallback = 0}) {
  if (value == null) return fallback;
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return fallback;
    // Coba int dulu, lalu double (untuk "50000.00") lalu round.
    final asInt = int.tryParse(trimmed);
    if (asInt != null) return asInt;
    final asDouble = double.tryParse(trimmed);
    if (asDouble != null) return asDouble.round();
  }
  return fallback;
}

bool parseJsonBool(dynamic value, {required bool fallback}) {
  if (value == null) return fallback;
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final v = value.trim().toLowerCase();
    if (v == 'true' || v == '1') return true;
    if (v == 'false' || v == '0') return false;
  }
  return fallback;
}

String? parseJsonString(dynamic value) {
  if (value == null) return null;
  final s = value.toString();
  return s;
}

String parseJsonStringOr(dynamic value, {String fallback = ''}) {
  final s = parseJsonString(value);
  if (s == null) return fallback;
  final trimmed = s.trim();
  return trimmed.isEmpty ? fallback : trimmed;
}
