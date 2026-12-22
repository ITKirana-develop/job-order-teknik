// Lokasi: lib/features/review/review_data.dart
// Review disimpan di memori aplikasi (belum ke server): hilang saat aplikasi
// ditutup, dan hanya terlihat di perangkat ini.
import 'package:flutter/foundation.dart';

import '../../core/session/app_session.dart';
import '../job_order/job_order_service.dart';
import 'review_access.dart';

class ReviewItem {
  ReviewItem({
    required this.id,
    required this.nomor,
    required this.judul,
    required this.penerima,
    required this.peranPenerima,
    required this.selesai,
    required this.pemilik,
    this.rating,
    this.tags = const [],
    this.pesan,
    this.pemberi,
    this.peranPemberi,
    this.tanggalReview,
  });

  final int id;
  final String nomor, judul, penerima, peranPenerima;

  /// Tanggal jadwal JO (kolom "Jadwal" di daftar).
  final DateTime selesai;

  /// Username pembuat JO yang memberi review.
  final String pemilik;

  /// JO ini milik user yang sedang login?
  bool get milikSaya =>
      pemilik.isNotEmpty && pemilik == AppSession.instance.currentUser?.username;

  int? rating;
  List<String> tags;
  String? pesan, pemberi, peranPemberi;
  DateTime? tanggalReview;

  bool get sudah => rating != null;

  /// Review dianggap baru jika masuk dalam 3 hari terakhir.
  bool get baru =>
      tanggalReview != null &&
      DateTime.now().difference(tanggalReview!).inDays < 3;
}

class ReviewStore extends ChangeNotifier {
  ReviewStore._();
  static final ReviewStore instance = ReviewStore._();

  static const pilihanTag = [
    'Tepat waktu',
    'Rapi',
    'Komunikatif',
    'Cepat tanggap',
    'Hasil memuaskan',
  ];

  final Map<String, ReviewItem> _peta = {};

  bool memuat = false;
  String? galat;

  List<ReviewItem> get items =>
      _peta.values.toList()..sort((a, b) => b.selesai.compareTo(a.selesai));

  /// Mengambil (atau membuat) catatan review untuk satu JO asli.
  ReviewItem untuk(JobOrderRingkas j) => _peta.putIfAbsent(j.nomor, () {
        final adaTeknisi = j.teknisi.trim().isNotEmpty && j.teknisi != '-';
        return ReviewItem(
          id: j.id,
          nomor: j.nomor,
          judul: j.judul,
          penerima: adaTeknisi ? j.teknisi : j.pj,
          peranPenerima: adaTeknisi ? 'Teknisi' : 'PJ Teknik',
          selesai: _tanggal(j.tanggal),
          pemilik: AppSession.instance.currentUser?.username ?? '',
        );
      });

  /// Memuat JO selesai milik user yang login.
  Future<void> muatJoSaya() async {
    memuat = true;
    galat = null;
    notifyListeners();
    try {
      final data = await JobOrderService.instance
          .ambilDaftar(status: 'completed', perPage: 50);
      for (final j in data.items) {
        if (milikSaya(j)) untuk(j);
      }
    } catch (e) {
      galat = '$e';
    }
    memuat = false;
    notifyListeners();
  }

  /// Simulasi kirim review (belum ke server).
  void kirim(ReviewItem item,
      {required int rating, required List<String> tags, String? pesan}) {
    final user = AppSession.instance.currentUser;
    item
      ..rating = rating
      ..tags = tags
      ..pesan = (pesan == null || pesan.trim().isEmpty) ? null : pesan.trim()
      ..pemberi = user?.name ?? 'Anda'
      ..peranPemberi = user?.roleName ?? 'Pembuat JO'
      ..tanggalReview = DateTime.now();
    notifyListeners();
  }

  static DateTime _tanggal(String teks) {
    final m = RegExp(r'(\d{1,2})/(\d{1,2})/(\d{2,4})').firstMatch(teks);
    if (m == null) return DateTime.now();
    var tahun = int.parse(m.group(3)!);
    if (tahun < 100) tahun += 2000;
    return DateTime(tahun, int.parse(m.group(2)!), int.parse(m.group(1)!));
  }
}

const _bulan = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

String tglPendek(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year % 100}';

String tglPanjang(DateTime d) => '${d.day} ${_bulan[d.month - 1]} ${d.year}';

String waktuLalu(DateTime d) {
  final hari = DateTime.now().difference(d).inDays;
  if (hari <= 0) return 'hari ini';
  if (hari < 7) return '$hari hari lalu';
  if (hari < 30) return '${hari ~/ 7} minggu lalu';
  return '${hari ~/ 30} bulan lalu';
}

String inisial(String nama) {
  final bagian =
      nama.trim().split(RegExp(r'[\s_,]+')).where((e) => e.isNotEmpty).toList();
  if (bagian.isEmpty) return '?';
  if (bagian.length == 1) return bagian.first[0].toUpperCase();
  return (bagian[0][0] + bagian[1][0]).toUpperCase();
}