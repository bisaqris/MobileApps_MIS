import '../../../auth/presentation/validators/auth_validator.dart';

abstract final class ProfileValidators {
  static String? name(String? v) => (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null;

  static String? email(String? v) => AuthValidators.email(v);

  static String? phone(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return 'Nomor telepon wajib diisi';
    if (!RegExp(r'^\+?\d{8,15}$').hasMatch(value)) return 'Nomor telepon tidak valid (8-15 digit)';
    return null;
  }

  static String? newPassword(String? v) {
    if (v == null || v.isEmpty) return null;
    if (v.length < 8) return 'Password minimal 8 karakter';
    return null;
  }

  static String? accountNumber(String? v, {required bool bankSelected}) {
    final value = v?.trim() ?? '';
    if (!bankSelected) return value.isEmpty ? null : 'Pilih bank terlebih dahulu';
    if (value.isEmpty) return 'Nomor rekening wajib diisi';
    if (!RegExp(r'^\d{6,20}$').hasMatch(value)) return 'Nomor rekening harus 6-20 digit angka';
    return null;
  }
}
