// Lokasi: lib/features/review/review_data.dart
// Review dibaca dan disimpan lewat server (route /user/job-orders/{id}/reviews).
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../core/network/api_client.dart';
import '../../core/session/app_session.dart';
import '../job_order/job_order_service.dart';

/// Satu baris di halaman Review: data JO ditambah (jika ada) satu review.
class ReviewItem {
  ReviewItem(this.jo, {this.bolehReview = false, Map? review})
      : rating = (review?['rating'] as num?)?.toInt(),
        tags = List<String>.from(review?['tags'] as List? ?? const []),
        pesan = review?['message'] as String?,
        pemberi = review?['reviewer_name'] as String?,
        peranPemberi = review?['reviewer_role'] as String?,
        tanggalReview =
            DateTime.tryParse('${review?['created_at'] ?? ''}')?.toLocal();

  final JobOrderRingkas jo;
  final bool bolehReview;
  final int? rating;
  final List<String> tags;
  final String? pesan, pemberi, peranPemberi;
  final DateTime? tanggalReview;

  int get id => jo.id;
  String get nomor => jo.nomor;
  String get judul => jo.judul;

  bool get _adaTeknisi => jo.teknisi.trim().isNotEmpty && jo.teknisi != '-';
  String get penerima => _adaTeknisi ? jo.teknisi : jo.pj;
  String get peranPenerima => _adaTeknisi ? 'Teknisi' : 'PJ Teknik';

  /// Tanggal jadwal JO (kolom "Jadwal" di daftar).
  DateTime get selesai => _tanggal(jo.tanggal);

  /// Muncul di tab "Yang saya nilai".
  bool get milikSaya => bolehReview || sudah;

  bool get sudah => rating != null;

  /// Review dianggap baru jika masuk dalam 3 hari terakhir.
  bool get baru =>
      tanggalReview != null &&
      DateTime.now().difference(tanggalReview!).inDays < 3;

  static DateTime _tanggal(String teks) {
    final m = RegExp(r'(\d{1,2})/(\d{1,2})/(\d{2,4})').firstMatch(teks);
    if (m == null) return DateTime.now();
    var tahun = int.parse(m.group(3)!);
    if (tahun < 100) tahun += 2000;
    return DateTime(tahun, int.parse(m.group(2)!), int.parse(m.group(1)!));
  }
}

/// Jawaban server untuk satu JO.
class ReviewJo {
  ReviewJo(this.jo, Map data)
      : bolehReview = data['boleh_review'] == true,
        teknisi = data['teknisi'] == true,
        reviews = List<Map>.from(data['reviews'] as List? ?? const []);

  final JobOrderRingkas jo;
  final bool bolehReview, teknisi;
  final List<Map> reviews;

  /// Review buatan user yang login (kosong jika belum menilai).
  ReviewItem get punyaSaya {
    final saya = reviews.where((r) => r['milik_saya'] == true);
    return ReviewItem(jo,
        bolehReview: bolehReview, review: saya.isEmpty ? null : saya.first);
  }

  /// Review dari orang lain yang boleh dilihat user ini.
  List<ReviewItem> get dariOrangLain => [
        for (final r in reviews)
          if (r['milik_saya'] != true) ReviewItem(jo, review: r),
      ];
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

  final Map<int, ReviewJo> _data = {};
  String? _user;

  bool memuat = false;
  String? galat;

  /// Kosongkan data kalau akun yang login berganti.
  void _cekUser() {
    final sekarang = AppSession.instance.currentUser?.username;
    if (sekarang != _user) {
      _data.clear();
      _user = sekarang;
    }
  }

  ReviewJo? untuk(int id) {
    _cekUser();
    return _data[id];
  }

  /// Tab "Yang saya nilai".
  List<ReviewItem> get items {
    _cekUser();
    return _data.values.map((d) => d.punyaSaya).toList()
      ..sort((a, b) => b.selesai.compareTo(a.selesai));
  }

  /// Tab "Review masuk".
  List<ReviewItem> get masuk {
    _cekUser();
    return [for (final d in _data.values) ...d.dariOrangLain];
  }

  Future<void> _ambil(JobOrderRingkas jo) async {
    _cekUser();
    final pemilikData = _user;
    final res = await ApiClient.instance.dio.get(
      '/user/job-orders/${jo.id}/reviews',
      options: Options(headers: {'Accept': 'application/json'}),
    );
    final data = res.data;
    if (data is! Map || data['success'] != true) {
      throw Exception('Balasan server tidak dikenali.');
    }
    // Abaikan jawaban yang datang setelah ganti akun.
    if (pemilikData == AppSession.instance.currentUser?.username) {
      _data[jo.id] = ReviewJo(jo, data);
    }
  }

  /// Memuat review satu JO (dipakai kartu di daftar JO).
  Future<void> muat(JobOrderRingkas jo) async {
    try {
      await _ambil(jo);
      notifyListeners();
    } catch (e) {
      debugPrint('Gagal memuat review ${jo.nomor}: $e');
    }
  }

  /// Memuat semua JO selesai beserta reviewnya (halaman Review).
  Future<void> muatJoSaya() async {
    memuat = true;
    galat = null;
    notifyListeners();
    try {
      _cekUser();
      final daftar = await JobOrderService.instance
          .ambilDaftar(status: 'completed', perPage: 50);
      // Diambil 5 sekaligus supaya server lokal tidak kewalahan.
      for (var i = 0; i < daftar.items.length; i += 5) {
        await Future.wait(daftar.items.skip(i).take(5).map(_ambil));
        notifyListeners();
      }
    } catch (e) {
      galat = '$e';
    }
    memuat = false;
    notifyListeners();
  }

  Future<void> kirim(ReviewItem item,
      {required int rating, required List<String> tags, String? pesan}) async {
    final token = await ApiClient.instance
        .ambilCsrfToken(path: '/user/job-orders');
    final res = await ApiClient.instance.dio.post(
      '/user/job-orders/${item.id}/reviews',
      data: {'rating': rating, 'tags': tags, 'message': pesan?.trim()},
      options: Options(
        contentType: Headers.jsonContentType,
        headers: {'X-CSRF-TOKEN': token, 'Accept': 'application/json'},
      ),
    );
    if (res.data is! Map || res.data['success'] != true) {
      throw Exception('Review tidak tersimpan.');
    }
    await muat(item.jo);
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