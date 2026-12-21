// Lokasi: lib/tes_koneksi.dart (file sementara, boleh dihapus nanti)
import 'package:flutter/material.dart';

import 'core/network/api_client.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  String hasil;
  try {
    final token = await ApiClient.instance.ambilCsrfToken();
    hasil = 'BERHASIL terhubung. Panjang token: ${token.length}';
  } catch (e) {
    hasil = 'GAGAL: $e';
  }
  debugPrint(hasil);
  runApp(MaterialApp(
    home: Scaffold(body: Center(child: SelectableText(hasil))),
  ));
}
