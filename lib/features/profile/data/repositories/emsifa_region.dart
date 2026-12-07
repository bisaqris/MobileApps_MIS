import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import '../../domain/entities/profile_region.dart';
import '../../domain/repositories/region_repository.dart';

class EmsifaRegionRepository implements RegionRepository {
  EmsifaRegionRepository([Dio? dio])
      : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: 'https://www.emsifa.com/api-wilayah-indonesia/api',
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 15),
            ));

  final Dio _dio;
  final _cache = <String, Future<List<Region>>>{};

  @override
  Future<List<Region>> provinces() => _load('/provinces.json');

  @override
  Future<List<Region>> cities(String provinceId) => _load('/regencies/$provinceId.json');

  @override
  Future<List<Region>> subdistricts(String cityId) => _load('/districts/$cityId.json');

  @override
  Future<List<Region>> villages(String subdistrictId) => _load('/villages/$subdistrictId.json');

  Future<List<Region>> _load(String path) {
    final cached = _cache[path];
    if (cached != null) return cached;

    final future = _fetch(path);
    _cache[path] = future;
    unawaited(future.then((_) {}, onError: (_) => _cache.remove(path)));
    return future;
  }

  Future<List<Region>> _fetch(String path) async {
    final res = await _dio.get<dynamic>(path);
    final raw = res.data;
    final decoded = raw is String ? jsonDecode(raw) : raw;
    if (decoded is! List) throw const FormatException('Format data wilayah tidak valid.');
    return [
      for (final item in decoded)
        if (item is Map)
          Region(id: item['id'].toString(), name: titleCaseRegion(item['name'].toString())),
    ];
  }
}

const _keepUpper = {'DKI', 'DI', 'NTB', 'NTT'};

String titleCaseRegion(String raw) {
  return raw
      .trim()
      .split(RegExp(r'\s+'))
      .map((w) {
        final upper = w.toUpperCase();
        if (_keepUpper.contains(upper)) return upper;
        if (w.isEmpty) return w;
        return w[0].toUpperCase() + w.substring(1).toLowerCase();
      })
      .join(' ');
}
