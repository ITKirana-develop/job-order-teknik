import 'package:dio/dio.dart';

import '../network/api_client.dart';

class AuthException implements Exception {
  AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  bool _loggedIn = false;

  bool get isLoggedIn => _loggedIn;

  Future<void> login({
    required String username,
    required String password,
  }) async {
    try {
      String token;
      try {
        token = await ApiClient.instance.ambilCsrfToken();
      } catch (_) {
        // Kemungkinan sesi lama masih aktif: akhiri, lalu coba lagi.
        await _logoutServer();
        token = await ApiClient.instance.ambilCsrfToken();
      }

      final response = await ApiClient.instance.dio.post(
        '/login',
        data: {'username': username, 'password': password},
        options: Options(headers: {'X-CSRF-TOKEN': token}),
      );

      final data = response.data;
      if (data is! Map || data['success'] != true) {
        throw AuthException('Balasan server tidak dikenali.');
      }
      _loggedIn = true;
    } on DioException catch (e) {
      throw AuthException(_pesanError(e));
    } on AuthException {
      rethrow;
    } catch (e) {
      throw AuthException('Login gagal: $e');
    }
  }

  Future<void> logout() async {
    try {
      await _logoutServer();
    } catch (_) {
      // Server tidak terjangkau: status di aplikasi tetap dihapus.
    } finally {
      _loggedIn = false;
    }
  }

  Future<void> _logoutServer() async {
    // Token diambil dari halaman yang hanya bisa dibuka setelah login.
    final token = await ApiClient.instance
        .ambilCsrfToken(path: '/user/job-orders');
    await ApiClient.instance.dio.post(
      '/logout',
      options: Options(headers: {'X-CSRF-TOKEN': token}),
    );
  }

  String _pesanError(DioException e) {
    switch (e.response?.statusCode) {
      case 422:
        return 'Login gagal. Periksa username dan password Anda.';
      case 419:
        return 'Sesi/CSRF tidak cocok (419).';
      case 429:
        return 'Terlalu banyak percobaan. Tunggu sebentar.';
      case null:
        return 'Tidak bisa terhubung ke server.';
      default:
        return 'Server error (${e.response?.statusCode}).';
    }
  }
}