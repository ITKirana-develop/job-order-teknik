// Lokasi: lib/features/notif/notif_store.dart
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:html/parser.dart' as html_parser;

import '../../core/network/api_client.dart';
import '../../core/session/app_session.dart';
import '../review/review_data.dart';

/// JO yang menunggu persetujuan user ini (dari halaman Pending Approvals).
class TugasApproval {
  const TugasApproval({
    required this.id,
    required this.nomor,
    required this.judul,
    required this.pembuat,
    required this.peran,
    required this.level,
    this.dibuat,
  });

  final int id;
  final String nomor, judul, pembuat, peran;

  /// 1 = persetujuan SPV, 2 = persetujuan Staff (bisa setujui atau tolak).
  final int level;
  final DateTime? dibuat;
}

/// Notifikasi tahap 1: "tugas saya". Dihitung dari data Laravel yang sudah
/// ada, jadi diperbarui saat aplikasi dibuka (bukan push saat tertutup).
class NotifStore extends ChangeNotifier {
  NotifStore._() {
    // Review yang baru dikirim langsung mengurangi jumlah notifikasi.
    ReviewStore.instance.addListener(notifyListeners);
  }
  static final NotifStore instance = NotifStore._();

  List<TugasApproval> approval = [];
  bool memuat = false;
  String? galat;

  String? _untuk; // username pemilik data saat ini
  DateTime? _terakhir;

  List<ReviewItem> get menungguReview => ReviewStore.instance.items
      .where((e) => e.milikSaya && !e.sudah)
      .toList();

  int get jumlah => approval.length + menungguReview.length;

  /// Dipanggil dari menu bawah; hanya memuat jika data sudah basi.
  void muatJikaPerlu() {
    final user = AppSession.instance.currentUser?.username;
    if (user == null || memuat) return;
    final basi = _untuk != user ||
        _terakhir == null ||
        DateTime.now().difference(_terakhir!) > const Duration(minutes: 2);
    if (basi) muat();
  }

  Future<void> muat() async {
    final user = AppSession.instance.currentUser?.username;
    if (user == null) return;
    if (_untuk != user) {
      approval = []; // ganti akun: jangan tampilkan data akun sebelumnya
      _untuk = user;
    }
    memuat = true;
    galat = null;
    notifyListeners();
    try {
      approval = await _ambilApproval();
    } catch (e) {
      galat = '$e';
    }
    await ReviewStore.instance.muatJoSaya();
    _terakhir = DateTime.now();
    memuat = false;
    notifyListeners();
  }

  Future<List<TugasApproval>> _ambilApproval() async {
    final response = await ApiClient.instance.dio.get<String>(
      '/user/job-orders/pending-approvals',
      options: Options(
        responseType: ResponseType.plain,
        headers: {'Accept': 'text/html'},
      ),
    );
    final document = html_parser.parse(response.data ?? '');
    final hasil = <TugasApproval>[];

    for (final row in document.querySelectorAll('tbody > tr')) {
      final c = row.children;
      if (c.length < 11) continue;

      final aksi = [
        for (final b in row.querySelectorAll('button')) b.attributes['onclick'] ?? '',
      ];
      int? id;
      for (final o in aksi) {
        final m = RegExp(r'viewJobOrderDetail\((\d+)\)').firstMatch(o);
        if (m != null) id = int.parse(m.group(1)!);
      }
      if (id == null) continue;

      hasil.add(TugasApproval(
        id: id,
        nomor: c[1].querySelector('strong')?.text.trim() ?? '-',
        judul: c[2].text.trim(),
        pembuat: c[3].nodes.isEmpty ? '-' : c[3].nodes.first.text?.trim() ?? '-',
        peran: c[3].querySelector('small')?.text.trim() ?? '',
        // Tombol Tolak hanya ada di tahap Staff (persetujuan 2).
        level: aksi.any((o) => o.contains('rejectJobOrder(')) ? 2 : 1,
        dibuat: _tanggal(c[9].text.trim()),
      ));
    }
    return hasil;
  }

  // "22 Dec 2026 08:37"
  static DateTime? _tanggal(String teks) {
    const bulan = {
      'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6,
      'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12,
    };
    final m = RegExp(r'(\d{1,2})\s+(\w{3})\w*\s+(\d{4})\s+(\d{1,2}):(\d{2})')
        .firstMatch(teks);
    final b = bulan[m?.group(2)?.toLowerCase()];
    if (m == null || b == null) return null;
    return DateTime(int.parse(m.group(3)!), b, int.parse(m.group(1)!),
        int.parse(m.group(4)!), int.parse(m.group(5)!));
  }
}
