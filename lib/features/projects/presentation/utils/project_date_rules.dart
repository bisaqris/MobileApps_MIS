/// Aturan validasi tanggal untuk Proyek & Task.
///
/// Dirujuk langsung dari:
/// - Web FE: `app/(dashboard)/projects/new/page.tsx` (validateStep1),
///   `app/(dashboard)/projects/[id]/edit/page.tsx` (validate),
///   `components/projects/AddTaskModal.tsx` (dueDate vs batas proyek).
/// - Web BE: `src/modules/projects/projects.service.ts` (validateDateOrder:
///   startDate <= endDate <= eventDate) dan
///   `src/modules/tasks/tasks.service.ts` (assertDueDateAfterProjectStart:
///   dueDate >= project.startDate).
///
/// Relasi proyek: Tanggal Mulai <= Deadline <= Tanggal Event
/// (field yang kosong diabaikan). Mode baru juga menolak tanggal di masa
/// lalu untuk Tanggal Event & Tanggal Mulai (seperti FE new).
/// Task: Batas Waktu harus dalam [Tanggal Mulai proyek, Deadline proyek]
/// bila batas tersebut diketahui (mirip AddTaskModal).
///
/// Semua perbandingan berdasarkan tanggal (tahun/bulan/hari), tanpa jam,
/// sehingga "hari ini" tetap sah dan tidak terpengaruh waktu.
///
/// Katakan tidak ada logika time-zone; payload API tetap ISO `YYYY-MM-DD`.
/// (Format tampilan `dd/MM/yyyy` ditangani di lapisan UI.)
library;

/// Validasi urutan tanggal proyek. Mengembalikan daftar pesan error Bahasa Indonesia.
/// [today] dipakai untuk aturan "tidak boleh masa lalu" pada mode baru
/// ([isNew] = true); default ke waktu sekarang.
List<String> validateProjectDateRules({
  DateTime? eventDate,
  DateTime? startDate,
  DateTime? endDate,
  DateTime? today,
  bool isNew = false,
}) {
  final errors = <String>[];
  final now = today ?? DateTime.now();

  if (isNew) {
    if (eventDate != null && _isBefore(eventDate, now)) {
      errors.add('Tanggal Event tidak boleh sebelum hari ini.');
    }
    if (startDate != null && _isBefore(startDate, now)) {
      errors.add('Tanggal Mulai tidak boleh sebelum hari ini.');
    }
  }

  if (startDate != null &&
      eventDate != null &&
      _isAfter(startDate, eventDate)) {
    errors.add('Tanggal Mulai tidak boleh melebihi Tanggal Event.');
  }
  if (startDate != null && endDate != null && _isAfter(startDate, endDate)) {
    errors.add('Tanggal Mulai tidak boleh melebihi Deadline.');
  }
  if (endDate != null && eventDate != null && _isAfter(endDate, eventDate)) {
    errors.add('Deadline tidak boleh melebihi Tanggal Event.');
  }

  return errors;
}

/// Validasi Batas Waktu task relatif batas proyek (mirroring AddTaskModal FE).
/// Jika batas proyek tidak diketahui, tidak ada kendala.
List<String> validateTaskDueDateRules({
  DateTime? dueDate,
  DateTime? projectStart,
  DateTime? projectEnd,
}) {
  final errors = <String>[];
  if (dueDate == null) return errors;
  if (projectStart != null && _isBefore(dueDate, projectStart)) {
    errors.add('Batas Waktu tidak boleh lebih awal dari Tanggal Mulai proyek.');
  }
  if (projectEnd != null && _isAfter(dueDate, projectEnd)) {
    errors.add('Batas Waktu tidak boleh melebihi Deadline proyek.');
  }
  return errors;
}

/// Pastikan [initial] berada di antara [first] dan [last] agar `showDatePicker`
/// tidak melempar assertion (initialDate wajib berada dalam rentang).
/// Penting saat membuka mode Edit dengan data lama yang melanggar constraint.
DateTime clampDateToRange(DateTime initial, DateTime first, DateTime last) {
  if (initial.isBefore(first)) return first;
  if (initial.isAfter(last)) return last;
  return initial;
}

bool _isBefore(DateTime a, DateTime b) =>
    a.year < b.year ||
    (a.year == b.year && a.month < b.month) ||
    (a.year == b.year && a.month == b.month && a.day < b.day);

bool _isAfter(DateTime a, DateTime b) => _isBefore(b, a);
