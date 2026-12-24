/// Formatter label status untuk UI (jangan tampilkan enum mentah ke user).
class StatusLabels {
  const StatusLabels._();

  static String task(String? raw) {
    switch ((raw ?? '').trim().toUpperCase()) {
      case 'TODO':
        return 'Belum Dikerjakan';
      case 'IN_PROGRESS':
      case 'IN PROGRESS':
        return 'Sedang Dikerjakan';
      case 'DONE':
        return 'Selesai';
      default:
        return _fallback(raw);
    }
  }

  static String document(String? raw) {
    switch ((raw ?? '').trim().toUpperCase()) {
      case 'DRAFT':
        return 'Draf';
      case 'SENT':
        return 'Terkirim';
      case 'APPROVED':
        return 'Disetujui';
      case 'REJECTED':
        return 'Ditolak';
      case 'PAID':
        return 'Lunas';
      case 'OVERDUE':
        return 'Jatuh Tempo';
      case 'PENDING':
        return 'Menunggu';
      case 'CANCELLED':
      case 'CANCELED':
        return 'Dibatalkan';
      default:
        return _fallback(raw);
    }
  }

  static String _fallback(String? raw) {
    final v = (raw ?? '').trim();
    if (v.isEmpty) return '-';
    return v;
  }
}
