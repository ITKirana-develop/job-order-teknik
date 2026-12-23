// Lokasi: lib/features/job_order/job_order_service.dart
import 'package:dio/dio.dart';
import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;

import '../../core/network/api_client.dart';
import 'job_order_detail_page.dart';

class JobOrderRingkas {
  JobOrderRingkas({
    required this.id,
    required this.nomor,
    required this.judul,
    required this.lokasi,
    required this.pembuat,
    required this.pj,
    required this.teknisi,
    required this.klasifikasi,
    required this.tanggal,
    required this.prioritas,
    required this.persetujuan,
    required this.status,
    required this.bisaProgres,
  });

  final int id;
  final String nomor, judul, lokasi, pembuat, pj, teknisi, klasifikasi, tanggal;
  // Nilai asli seperti di web, mis. '2', 'approved_by_spv', 'in_progress'.
  final String prioritas, persetujuan, status;
  // true jika web menampilkan tombol Update Progress untuk user ini.
  final bool bisaProgres;
}

class HalamanJobOrder {
  HalamanJobOrder(this.items, this.total);
  final List<JobOrderRingkas> items;
  final int total;
}

class OpsiForm {
  const OpsiForm({required this.divisi, required this.subArea});
  final Map<String, ({String nama, String kode})> divisi, subArea;
}

class JobOrderService {
  JobOrderService._();
  static final JobOrderService instance = JobOrderService._();

  /// Membaca daftar Job Order dari halaman HTML (sudah disaring per role).
  Future<HalamanJobOrder> ambilDaftar({
    int page = 1,
    int perPage = 10,
    String search = '',
    String status = '',
    String priority = '',
    String classification = '',
    String approval = '',
  }) async {
    final response = await ApiClient.instance.dio.get<String>(
      '/user/job-orders',
      queryParameters: {
        'page': page,
        'per_page': perPage,
        if (search.isNotEmpty) 'search': search,
        if (status.isNotEmpty) 'status': status,
        if (priority.isNotEmpty) 'priority': priority,
        if (classification.isNotEmpty) 'classification': classification,
        if (approval.isNotEmpty) 'approval_status': approval,
      },
      options: Options(
        responseType: ResponseType.plain,
        headers: {'Accept': 'text/html'},
      ),
    );

    final document = html_parser.parse(response.data ?? '');
    final table = document.querySelector('#jobOrdersTable');
    if (table == null) {
      throw Exception('Tabel tidak ditemukan. Mungkin sesi login habis.');
    }

    final hasil = <JobOrderRingkas>[];
    for (final row in table.querySelectorAll('tbody > tr')) {
      final cells = row.children;
      final tombol = row.querySelector('.view-job-order');
      // Baris "No job orders found" tidak punya tombol lihat.
      if (tombol == null || cells.length < 15) continue;

      final id = int.tryParse(tombol.attributes['data-job-order-id'] ?? '');
      if (id == null) continue;

      final pj = cells[5]
          .querySelectorAll('span.badge')
          .map((e) => _nama(e.attributes['title']))
          .join(', ');

      hasil.add(
        JobOrderRingkas(
          id: id,
          nomor: _teks(cells[1].querySelector('strong')),
          // Teks di tabel dipotong, versi lengkap ada di atribut title.
          judul: cells[2].attributes['title'] ?? _teks(cells[2]),
          lokasi: cells[3].attributes['title'] ?? _teks(cells[3]),
          pembuat: _nama(cells[4].querySelector('div')?.attributes['title']),
          pj: pj.isEmpty ? '-' : pj,
          teknisi: cells[6].querySelector('div')?.attributes['title'] ?? '-',
          klasifikasi:
              cells[7].querySelector('span.badge')?.attributes['title'] ?? '',
          tanggal: _teks(cells[8]),
          prioritas: const {'L': '1', 'M': '2', 'H': '3', 'U': '4'}[
                  _teks(cells[11].querySelector('span.badge'))] ??
              '',
          // title "Approved By Spv" menjadi 'approved_by_spv'.
          persetujuan: (cells[12]
                      .querySelector('span.badge')
                      ?.attributes['title'] ??
                  '')
              .trim()
              .toLowerCase()
              .replaceAll(' ', '_'),
          status: const {
                'Pending': 'pending',
                'Progress': 'in_progress',
                'Wait Part': 'waiting_sparepart',
                'Done': 'completed',
                'Cancel': 'cancelled',
              }[_teks(cells[13].querySelector('span.badge'))] ??
              '',
          bisaProgres: row.querySelector('.update-progress-btn') != null,
        ),
      );
    }

    final info = RegExp(r'Showing\s+\d+\s+to\s+\d+\s+of\s+(\d+)\s+entries')
        .firstMatch(response.data ?? '');
    final total = int.tryParse(info?.group(1) ?? '') ?? hasil.length;
    return HalamanJobOrder(hasil, total);
  }

  /// Detail satu Job Order (route ini membalas JSON).
  Future<JobOrderDetail> ambilDetail(int id) async {
    try {
      final response =
          await ApiClient.instance.dio.get('/user/job-orders/$id/get-detail');
      final data = response.data;
      if (data is! Map || data['success'] != true) {
        throw Exception('Balasan server tidak dikenali.');
      }
      final json = Map<String, dynamic>.from(data);
      // Deskripsi dari web berisi tag HTML (<br>, <strong>): jadikan teks biasa.
      final jo = json['jobOrder'];
      if (jo is Map && jo['description'] is String) {
        json['jobOrder'] = {
          ...Map<String, dynamic>.from(jo),
          'description': _bersihkanHtml(jo['description'] as String),
        };
      }
      // Laravel mengirim teks ini jika teknisi belum ada.
      if (json['technician_names'] == 'No Technician Assigned') {
        json['technician_names'] = null;
      }
      return JobOrderDetail.fromResponse(json);
    } on DioException catch (e) {
      throw Exception(switch (e.response?.statusCode) {
        401 => 'Sesi login habis. Silakan login lagi.',
        403 => 'Anda tidak berhak melihat Job Order ini.',
        404 => 'Job Order tidak ditemukan.',
        final kode => 'Gagal memuat detail (${kode ?? 'tidak terhubung'}).',
      });
    }
  }

  /// Hak approve/reject dibaca dari tombol di halaman web,
  /// sehingga aturannya persis mengikuti Laravel.
  Future<({bool setujui, bool tolak, bool pj, bool teknisi, bool progres})>
      ambilHak(int id, String nomor) async {
    final response = await ApiClient.instance.dio.get<String>(
      '/user/job-orders',
      queryParameters: {'search': nomor, 'per_page': 50},
      options: Options(
        responseType: ResponseType.plain,
        headers: {'Accept': 'text/html'},
      ),
    );
    final document = html_parser.parse(response.data ?? '');
    bool ada(String fungsi) => document
        .querySelectorAll('#jobOrdersTable button')
        .any((b) => (b.attributes['onclick'] ?? '').contains('$fungsi($id,'));
    bool tombol(String kelas) => document.querySelector(
            '#jobOrdersTable .$kelas[data-job-order-id="$id"]') !=
        null;
    return (
      setujui: ada('approveJobOrder'),
      tolak: ada('rejectJobOrder'),
      pj: tombol('assign-pj-btn'),
      teknisi: tombol('assign-tech-btn'),
      progres: tombol('update-progress-btn'),
    );
  }

  Future<void> setujui(int id, String catatan) => _kirimKeputusan(
        id,
        'approve',
        {'notes': catatan},
        const ['approved_by_spv', 'approved'],
      );

  Future<void> tolak(int id, String alasan) => _kirimKeputusan(
        id,
        'reject',
        {'rejection_reason': alasan},
        const ['rejected'],
      );

  Future<void> _kirimKeputusan(
    int id,
    String aksi,
    Map<String, String> isi,
    List<String> statusBerhasil,
  ) async {
    final sebelum = (await ambilDetail(id)).approvalStatus;
    final token = await ApiClient.instance
        .ambilCsrfToken(path: '/user/job-orders');
    try {
      await ApiClient.instance.dio.post(
        '/user/job-orders/$id/$aksi',
        data: isi,
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
          headers: {'X-CSRF-TOKEN': token},
        ),
      );
    } on DioException {
      // Route ini membalas redirect, jadi hasilnya dipastikan di bawah.
    }
    final sesudah = (await ambilDetail(id)).approvalStatus;
    if (sesudah == sebelum || !statusBerhasil.contains(sesudah)) {
      throw Exception('Keputusan tidak tersimpan. Cek hak akses atau status JO.');
    }
  }

  /// Pilihan divisi dan line produksi dibaca dari form web,
  /// supaya ID-nya sama dengan database.
  Future<OpsiForm> ambilOpsiForm() async {
    final response = await ApiClient.instance.dio.get<String>(
      '/user/job-orders/create',
      options: Options(
        responseType: ResponseType.plain,
        headers: {'Accept': 'text/html'},
      ),
    );
    final document = html_parser.parse(response.data ?? '');
    if (document.querySelector('#division_id') == null) {
      throw Exception('Form tidak ditemukan. Mungkin sesi login habis.');
    }

    // "Nama (KODE)" menjadi nama dan kode.
    Map<String, ({String nama, String kode})> baca(String selector) => {
          for (final o in document.querySelectorAll('$selector option'))
            if ((o.attributes['value'] ?? '').isNotEmpty)
              o.attributes['value']!: () {
                final m = RegExp(r'^(.*?)\s*\(([^()]*)\)\s*$')
                    .firstMatch(o.text.trim());
                return (
                  nama: m?.group(1) ?? o.text.trim(),
                  kode: m?.group(2) ?? '',
                );
              }(),
        };

    return OpsiForm(
      divisi: baca('#division_id'),
      subArea: baca('#sub_area_id'),
    );
  }

  /// Membuat Job Order baru (sama dengan form di web).
  Future<String> buatBaru({
    required String judul,
    required String deskripsi,
    required String lokasi,
    required String klasifikasi,
    required int prioritas,
    String? subArea,
    String? divisi,
    String? kategoriMaintenance,
    List<int>? foto,
    String? namaFoto,
  }) async {
    final token = await ApiClient.instance
        .ambilCsrfToken(path: '/user/job-orders/create');
    final form = FormData.fromMap({
      'title': judul,
      'description': deskripsi,
      'main_location': lokasi,
      'classification': klasifikasi,
      'priority': prioritas,
      if (subArea != null) 'sub_area_id': subArea,
      if (divisi != null) 'division_id': divisi,
      if (kategoriMaintenance != null) ...{
        'is_maintenance_related': '1',
        'maintenance_category': kategoriMaintenance,
      },
      if (foto != null)
        'initial_attachment': MultipartFile.fromBytes(
          foto,
          filename: namaFoto ?? 'foto.jpg',
        ),
    });

    try {
      final response = await ApiClient.instance.dio.post(
        '/user/job-orders',
        data: form,
        options: Options(headers: {'X-CSRF-TOKEN': token}),
      );
      final data = response.data;
      if (data is Map && data['success'] == true) {
        return '${data['job_number'] ?? ''}';
      }
      throw Exception('Balasan server tidak dikenali.');
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map) {
        final errors = data['errors'];
        if (errors is Map && errors.isNotEmpty) {
          throw Exception(errors.values
              .expand((v) => v is List ? v : [v])
              .map((v) => '• $v')
              .join('\n'));
        }
        if (data['message'] != null) throw Exception('${data['message']}');
      }
      throw Exception(e.response?.statusCode == 419
          ? 'Sesi/CSRF tidak cocok (419).'
          : 'Tidak bisa terhubung ke server.');
    }
  }

  String _bersihkanHtml(String teks) {
    if (!teks.contains('<')) return teks;
    final bersih = teks
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</(p|div|li)>', caseSensitive: false), '\n');
    return (html_parser.parseFragment(bersih).text ?? teks)
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }

  String _teks(Element? element) => element?.text.trim() ?? '-';

  // "Nama - Role" menjadi "Nama".
  String _nama(String? title) => title?.split(' - ').first.trim() ?? '-';
}
