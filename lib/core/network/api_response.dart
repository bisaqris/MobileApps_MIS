import 'package:dio/dio.dart';

dynamic unwrapApiData(dynamic body) {
  if (body is Map<String, dynamic> && body.containsKey('data')) {
    return body['data'];
  }
  return body;
}

String extractApiErrorMessage(
  DioException e, {
  String fallback = 'Terjadi kesalahan. Silakan coba lagi.',
}) {
  final response = e.response;
  if (response != null) {
    final data = response.data;
    if (data is Map<String, dynamic>) {
      final msg = data['message'];
      if (msg is String && msg.isNotEmpty) return msg;
      if (msg is List && msg.isNotEmpty) return msg.first.toString();
    }
    if (response.statusCode == 401) {
      return 'Email atau password salah.';
    }
    if (response.statusCode == 403) {
      return 'Anda tidak memiliki akses untuk tindakan ini.';
    }
    if (response.statusCode == 404) {
      return 'Data tidak ditemukan.';
    }
    if (response.statusCode == 429) {
      return 'Terlalu banyak percobaan. Silakan tunggu sebentar.';
    }
    if (response.statusCode != null && response.statusCode! >= 500) {
      return 'Server sedang mengalami gangguan (${response.statusCode}).';
    }
  }

  switch (e.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
      return 'Koneksi timeout. Periksa jaringan Anda.';
    case DioExceptionType.connectionError:
      return 'Tidak dapat terhubung ke server.';
    default:
      return fallback;
  }
}
