// Lokasi: lib/core/network/api_client.dart
import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:flutter/foundation.dart';

class ApiClient {
  ApiClient._() {
    dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          // Minta Laravel membalas JSON, bukan halaman HTML.
          'Accept': 'application/json',
          'X-Requested-With': 'XMLHttpRequest',
        },
      ),
    );

    // Di Android, cookie session disimpan oleh aplikasi.
    // Di Web, browser yang mengurus cookie (CookieManager tidak boleh dipakai).
    if (!kIsWeb) {
      dio.interceptors.add(CookieManager(cookieJar));
    }
  }

  static final ApiClient instance = ApiClient._();

  late final Dio dio;

  // Sementara disimpan di memori: hilang jika aplikasi ditutup.
  final CookieJar cookieJar = CookieJar();

  // Web: alamat Flutter sendiri, lalu diteruskan proxy ke Laravel.
  // Android: langsung ke Laravel.
  static String get baseUrl {
    if (kIsWeb) return Uri.base.origin;
    return const String.fromEnvironment(
      'BASE_URL',
      defaultValue: 'http://129.168.9.90:8000',
    );
  }

  /// Mengambil token CSRF dari HTML halaman Laravel.
  Future<String> ambilCsrfToken({String path = '/login'}) async {
    final response = await dio.get<String>(
      path,
      options: Options(
        responseType: ResponseType.plain,
        headers: {'Accept': 'text/html'},
      ),
    );

    final html = response.data ?? '';
    final match =
        RegExp(r'name="_token"[^>]*value="([^"]+)"').firstMatch(html) ??
            RegExp(r'name="csrf-token"[^>]*content="([^"]+)"').firstMatch(html);

    if (match == null) {
      throw Exception('Token CSRF tidak ditemukan di halaman $path');
    }
    return match.group(1)!;
  }
}