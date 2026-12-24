import 'package:flutter_test/flutter_test.dart';
import 'package:mis_app/features/projects/presentation/utils/project_date_rules.dart';

DateTime _d(int y, int m, int day) => DateTime(y, m, day);

void main() {
  group('validateProjectDateRules', () {
    test('urutan valid: Mulai <= Deadline <= Event (mode edit)', () {
      final errors = validateProjectDateRules(
        eventDate: _d(2026, 12, 31),
        startDate: _d(2026, 1, 1),
        endDate: _d(2026, 6, 30),
        isNew: false,
      );
      expect(errors, isEmpty);
    });

    test('Tanggal Mulai melebihi Tanggal Event', () {
      final errors = validateProjectDateRules(
        eventDate: _d(2026, 1, 10),
        startDate: _d(2026, 2, 1),
        isNew: false,
      );
      expect(errors, anyElement(contains('Tanggal Mulai')));
      expect(errors, anyElement(contains('Tanggal Event')));
    });

    test('Tanggal Mulai melebihi Deadline', () {
      final errors = validateProjectDateRules(
        startDate: _d(2026, 5, 1),
        endDate: _d(2026, 4, 1),
        isNew: false,
      );
      expect(errors, anyElement(contains('Deadline')));
    });

    test('Deadline melebihi Tanggal Event', () {
      final errors = validateProjectDateRules(
        eventDate: _d(2026, 3, 1),
        startDate: _d(2026, 1, 1),
        endDate: _d(2026, 5, 1),
        isNew: false,
      );
      expect(errors, anyElement(contains('Deadline')));
      expect(errors, anyElement(contains('Tanggal Event')));
    });

    test('mode baru: tolak tanggal Event di masa lalu', () {
      final today = _d(2026, 6, 15);
      final errors = validateProjectDateRules(
        eventDate: _d(2026, 6, 14),
        startDate: _d(2026, 6, 20),
        today: today,
        isNew: true,
      );
      expect(errors,
          anyElement(contains('Tanggal Event tidak boleh sebelum hari ini')));
    });

    test('mode baru: tolak Tanggal Mulai di masa lalu', () {
      final today = _d(2026, 6, 15);
      final errors = validateProjectDateRules(
        eventDate: _d(2026, 12, 31),
        startDate: _d(2026, 6, 10),
        today: today,
        isNew: true,
      );
      expect(errors,
          anyElement(contains('Tanggal Mulai tidak boleh sebelum hari ini')));
    });

    test('mode baru: tanggal hari ini sah & relasi valid', () {
      final today = _d(2026, 6, 15);
      final errors = validateProjectDateRules(
        eventDate: _d(2026, 12, 31),
        startDate: today,
        endDate: _d(2026, 7, 1),
        today: today,
        isNew: true,
      );
      expect(errors, isEmpty);
    });

    test('field opsional diabaikan', () {
      expect(
        validateProjectDateRules(eventDate: _d(2026, 1, 1), isNew: false),
        isEmpty,
      );
      expect(
        validateProjectDateRules(startDate: _d(2026, 1, 1), isNew: false),
        isEmpty,
      );
    });
  });

  group('validateTaskDueDateRules', () {
    test('due date sebelum Tanggal Mulai proyek', () {
      final errors = validateTaskDueDateRules(
        dueDate: _d(2026, 1, 1),
        projectStart: _d(2026, 2, 1),
        projectEnd: _d(2026, 6, 1),
      );
      expect(errors, anyElement(contains('lebih awal')));
    });

    test('due date setelah Deadline proyek', () {
      final errors = validateTaskDueDateRules(
        dueDate: _d(2026, 7, 1),
        projectStart: _d(2026, 1, 1),
        projectEnd: _d(2026, 6, 1),
      );
      expect(errors, anyElement(contains('melebihi Deadline')));
    });

    test('due date dalam batas proyek sah', () {
      expect(
        validateTaskDueDateRules(
          dueDate: _d(2026, 3, 1),
          projectStart: _d(2026, 1, 1),
          projectEnd: _d(2026, 6, 1),
        ),
        isEmpty,
      );
    });

    test('tanpa batas proyek tidak ada kendala', () {
      expect(
        validateTaskDueDateRules(dueDate: _d(2026, 3, 1)),
        isEmpty,
      );
      expect(validateTaskDueDateRules(), isEmpty);
    });
  });

  group('clampDateToRange', () {
    test('initial sebelum firstDate -> dipakai firstDate', () {
      expect(
        clampDateToRange(_d(2025, 1, 1), _d(2026, 1, 1), _d(2026, 12, 31)),
        _d(2026, 1, 1),
      );
    });

    test('initial setelah lastDate -> dipakai lastDate', () {
      expect(
        clampDateToRange(_d(2027, 1, 1), _d(2026, 1, 1), _d(2026, 12, 31)),
        _d(2026, 12, 31),
      );
    });

    test('initial di dalam rentang tidak berubah', () {
      expect(
        clampDateToRange(_d(2026, 6, 15), _d(2026, 1, 1), _d(2026, 12, 31)),
        _d(2026, 6, 15),
      );
    });
  });
}
