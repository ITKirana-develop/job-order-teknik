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
  });

  final int id;
  final String nomor, judul, lokasi, pembuat, pj, teknisi, klasifikasi, tanggal;
  // Nilai asli seperti di web, mis. '2', 'approved_by_spv', 'in_progress'.
  final String prioritas, persetujuan, status;
}

class HalamanJobOrder {
  HalamanJobOrder(this.items, this.total);
  final List<JobOrderRingkas> items;
  final int total;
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

  String _teks(Element? element) => element?.text.trim() ?? '-';

  // "Nama - Role" menjadi "Nama".
  String _nama(String? title) => title?.split(' - ').first.trim() ?? '-';
}