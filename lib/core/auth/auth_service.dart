class AuthException implements Exception {
  AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Sesi login. Sementara masih di memori (hilang saat aplikasi ditutup).
///
/// TODO saat API K-WEED siap:
/// - login(): kirim username & password, terima token
/// - simpan token dengan flutter_secure_storage (jangan SharedPreferences)
/// - logout(): cabut token di server, lalu hapus dari penyimpanan
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  String? _token;

  bool get isLoggedIn => _token != null;

  Future<void> login({
    required String username,
    required String password,
  }) async {
    await Future.delayed(const Duration(milliseconds: 900));
    _token = 'dummy-token';
  }

  Future<void> logout() async {
    _token = null;
  }
}
