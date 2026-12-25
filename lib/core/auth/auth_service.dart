import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;

import '../network/api_client.dart';
import '../session/app_session.dart';
import '../session/user_model.dart';

class AuthException implements Exception {
  AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  bool get isLoggedIn => AppSession.instance.isLoggedIn;

  Future<void> login({
    required String username,
    required String password,
  }) async {
    try {
      try {
        await _masuk(username, password);
      } on DioException catch (e) {
        // Server menolak (password salah dll): jangan diulang.
        if (e.response != null) rethrow;
        // Sambungan pertama kadang gagal: coba sekali lagi otomatis.
        debugPrint('LOGIN diulang: ${e.type} ${e.requestOptions.path} ${e.error}');
        await Future<void>.delayed(const Duration(milliseconds: 500));
        await _masuk(username, password);
      }
    } on DioException catch (e) {
      throw AuthException(_pesanError(e));
    } on AuthException {
      rethrow;
    } catch (e) {
      throw AuthException('Login gagal: $e');
    }
  }

  Future<void> _masuk(String username, String password) async {
    AppSession.instance.clear();

    // Jika session lama masih aktif di Laravel, akhiri dulu.
    final home = await _ambilHalaman('/home');
    if (home.querySelector('#logout-form') != null) {
      await _logoutServer();
    }

    final token = await ApiClient.instance.ambilCsrfToken();
    final response = await ApiClient.instance.dio.post(
      '/login',
      data: {'username': username, 'password': password},
      options: Options(headers: {'X-CSRF-TOKEN': token}),
    );

    final data = response.data;
    if (data is! Map || data['success'] != true) {
      throw AuthException('Balasan server tidak dikenali.');
    }

    await _muatUser(username);
  }

  /// Membaca ulang menu dan data user untuk tarik-muat-ulang di Beranda.
  Future<void> muatUlangUser() async {
    final user = AppSession.instance.currentUser;
    if (user != null) await _muatUser(user.username);
  }

  Future<void> logout() async {
    try {
      await _logoutServer();
    } catch (_) {
      // Server tidak terjangkau: session di aplikasi tetap dihapus.
    } finally {
      AppSession.instance.clear();
    }
  }

  /// Membaca data user dari halaman Laravel, lalu menyimpannya ke AppSession.
  Future<void> _muatUser(String username) async {
    final home = await _ambilHalaman('/home');

    // Nama ada di navbar (layouts/tech-app.blade.php).
    final name =
        home.querySelector('.navbar a.dropdown-toggle')?.text.trim() ?? '';
    if (name.isEmpty) {
      throw AuthException('Data user tidak ditemukan di halaman /home.');
    }

    // Terakhir login ada di welcome.blade.php.
    String? lastLogin;
    for (final p in home.querySelectorAll('.welcome-section p')) {
      final teks = p.text.trim();
      if (teks.startsWith('Terakhir login:')) {
        lastLogin = teks.substring('Terakhir login:'.length).trim();
      }
    }

    // Role hanya ditampilkan Laravel untuk role tertentu.
    String? roleName;
    try {
      final jobOrders = await _ambilHalaman('/user/job-orders');
      for (final h6 in jobOrders.querySelectorAll('.alert h6')) {
        final teks = h6.text.trim();
        if (teks.startsWith('Your Role:')) {
          roleName = teks.substring('Your Role:'.length).trim();
        }
      }
    } on DioException catch (_) {
      // Role bersifat opsional: login tetap dilanjutkan.
    }

    AppSession.instance.setUser(
      UserModel(
        id: null,
        name: name,
        username: username,
        roleName: roleName,
        lastLogin: lastLogin,
        menus: HomeMenu.baca(home),
      ),
    );

    // Sementara, untuk testing.
    debugPrint('USER: $name | $username | $roleName | $lastLogin');
  }

  Future<Document> _ambilHalaman(String path) async {
    final response = await ApiClient.instance.dio.get<String>(
      path,
      options: Options(
        responseType: ResponseType.plain,
        // Minta halaman HTML biasa, bukan balasan AJAX.
        headers: {'Accept': 'text/html', 'X-Requested-With': ''},
      ),
    );
    return html_parser.parse(response.data ?? '');
  }

  Future<void> _logoutServer() async {
    final token = await ApiClient.instance.ambilCsrfToken(path: '/home');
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