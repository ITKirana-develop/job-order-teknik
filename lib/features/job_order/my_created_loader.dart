// Lokasi: lib/features/job_order/my_created_loader.dart
import 'package:dio/dio.dart';
import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;

import '../../core/network/api_client.dart';
import 'my_created_job_orders_page.dart';

/// Membaca halaman web /user/job-orders/my-created (HANYA JO buatan user
/// yang login). Laravel membatasi halaman ini untuk Divisi Teknik dan
/// Super Admin; akun lain akan mendapat 403.
Future<JobOrderResult> muatJoSayaAsli(JobOrderQuery query) async {
  final Response<String> response;
  try {
    response = await ApiClient.instance.dio.get<String>(
      '/user/job-orders/my-created',
      queryParameters: query.toParams(),
      options: Options(
        responseType: ResponseType.plain,
        headers: {'Accept': 'text/html'},
      ),
    );
  } on DioException catch (e) {
    if (e.response?.statusCode == 403) {
      throw Exception('Halaman ini hanya untuk Divisi Teknik dan Super Admin.');
    }
    rethrow;
  }

  final html = response.data ?? '';
  final document = html_parser.parse(html);
  if (document.querySelector('.view-job-order') == null &&
      !html.contains('Belum ada job order yang Anda buat')) {
    throw Exception('Halaman tidak dikenali. Mungkin sesi login habis.');
  }

  String teks(Element? e) => e?.text.trim() ?? '';
  DateTime? tanggal(String s) {
    final m = RegExp(r'(\d{1,2})/(\d{1,2})/(\d{4})').firstMatch(s);
    return m == null
        ? null
        : DateTime(int.parse(m.group(3)!), int.parse(m.group(2)!), int.parse(m.group(1)!));
  }

  const statusRaw = {
    'Pending': 'pending',
    'In Progress': 'in_progress',
    'Waiting Sparepart': 'waiting_sparepart',
    'Completed': 'completed',
    'Cancelled': 'cancelled',
  };
  const prioritas = {'Low': 1, 'Medium': 2, 'High': 3, 'Urgent': 4};

  final items = <JobOrderItem>[];
  for (final row in document.querySelectorAll('tbody > tr')) {
    final tombol = row.querySelector('.view-job-order');
    final c = row.children;
    final id = int.tryParse(tombol?.attributes['data-job-order-id'] ?? '');
    if (tombol == null || id == null || c.length < 11) continue;

    final pjBadges = c[4].querySelectorAll('span.badge');
    final primary = pjBadges.where((b) => b.classes.contains('bg-primary'));

    items.add(JobOrderItem(
      id: id,
      number: teks(c[1].querySelector('strong')),
      // Web memotong judul 40 karakter; versi lengkap ada di halaman detail.
      title: teks(c[2]),
      location: teks(c[3]),
      classification: teks(c[6]),
      status: statusRaw[teks(c[10].querySelector('span.badge'))] ?? '',
      flowStatus: teks(c[10].querySelector('small')),
      priority: prioritas[teks(c[9])] ?? 0,
      primaryPj: primary.isEmpty ? null : primary.first.attributes['title'],
      pjs: [for (final b in pjBadges) b.attributes['title'] ?? teks(b)],
      technicians: [
        for (final b in c[5].querySelectorAll('span.badge'))
          b.attributes['title'] ?? teks(b),
      ],
      startDate: tanggal(teks(c[7])),
      endDate: tanggal(teks(c[8])),
    ));
  }

  // Kartu statistik: label (Total, Pending, ...) diikuti angkanya.
  int kartu(String label) {
    for (final e in document.querySelectorAll('.text-xs')) {
      if (teks(e).toLowerCase() == label) {
        return int.tryParse(teks(e.parent?.querySelector('.h5'))) ?? 0;
      }
    }
    return 0;
  }

  final info = RegExp(r'of\s+(\d+)\s+entries').firstMatch(html);
  final total = int.tryParse(info?.group(1) ?? '') ?? kartu('total');

  final klasifikasi = <String, String>{
    for (final o in document.querySelectorAll('select[name="classification"] option'))
      if ((o.attributes['value'] ?? '').isNotEmpty) o.attributes['value']!: teks(o),
  };

  return JobOrderResult(
    items: items,
    classifications: klasifikasi,
    total: total > 0 ? total : items.length,
    pending: kartu('pending'),
    inProgress: kartu('in progress'),
    completed: kartu('completed'),
  );
}
