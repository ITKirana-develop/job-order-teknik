// lib/features/job_order/job_order_list_page.dart
import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/navigation/app_routes.dart';
import 'filter_sheets.dart';
import 'job_order_detail_page.dart';

const _navy = Color(0xFF193A65);
const _blue = Color(0xFF0A93D1);
const _ink = Color(0xFF141413);
const _bg = Color(0xFFF3F0E8);
const _line = Color(0xFFDFDCD3);

// Nilai filter sama dengan model JobOrder di web
const _statuses = {
  'draft': 'Draft', 'pending': 'Pending', 'in_progress': 'In Progress',
  'waiting_sparepart': 'Waiting Sparepart', 'completed': 'Done', 'cancelled': 'Cancelled',
};
const _priorities = {'1': 'Rendah', '2': 'Sedang', '3': 'Tinggi', '4': 'Mendesak'};
const _classifications = {
  'electricity': 'Electricity', 'forklift': 'Forklift',
  'IQF-ABF-CPF-ICE FLAKE': 'IQF-ABF-CPF-ICE FLAKE',
  'Mayekawa-CSR-CHILL-AC': 'Mayekawa-CSR-CHILL-AC',
  'Produksi': 'Produksi', 'Sipil': 'Sipil', 'Workshop': 'Workshop', 'WTP-WWTP': 'WTP-WWTP',
};
const _approvals = {
  'draft': 'Draft', 'pending_approval': 'SPV OK',
  'approved': 'Disetujui', 'rejected': 'Ditolak',
};
const _perPages = {'10': '10 per halaman', '25': '25 per halaman', '50': '50 per halaman'};

class _Job {
  const _Job(this.number, this.title, this.location, this.status, this.classification,
      this.approval, this.priority, this.creator, this.date,
      {this.pj = '-', this.technician = '-'});
  final String number, title, location, status, classification, approval, priority;
  final String creator, date, pj, technician;
}

// TODO: ganti data contoh ini dengan data dari API Laravel
const _sample = [
  _Job('JO-000043', 'Aku test job order', 'Produksi, CSR', 'pending', 'forklift',
      'approved', '2', 'Pj Sarpras test', '30/10/26'),
  _Job('JO-000042', 'Test job order sarpras', 'Produksi, LINE 1', 'pending', 'Sipil',
      'pending_approval', '2', 'Pj Sarpras test', '30/10/26'),
  _Job('JO-000038', 'Test job order CSR', 'Produksi, CSR', 'completed',
      'Mayekawa-CSR-CHILL-AC', 'approved', '4', 'PJ CSR', '28/09/26',
      pj: 'PJ Technic', technician: 'TestPjTech, teknisi-1'),
];

class JobOrderListPage extends StatefulWidget {
  const JobOrderListPage({super.key});

  @override
  State<JobOrderListPage> createState() => _JobOrderListPageState();
}

class _JobOrderListPageState extends State<JobOrderListPage> {
  final _search = TextEditingController();
  final Map<String, String> _filter = {}; // pilihan di chip
  Map<String, String> _applied = {}; // yang sedang dipakai
  String _query = '';
  int _page = 1;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<_Job> get _results => _sample.where((j) {
        bool ok(String key, String value) => (_applied[key] ?? '').isEmpty || _applied[key] == value;
        return '${j.number} ${j.title} ${j.location}'.toLowerCase().contains(_query) &&
            ok('status', j.status) &&
            ok('priority', j.priority) &&
            ok('class', j.classification) &&
            ok('approval', j.approval);
      }).toList();

  void _apply() {
    FocusScope.of(context).unfocus();
    setState(() {
      _applied = Map.of(_filter);
      _query = _search.text.trim().toLowerCase();
      _page = 1;
    });
  }

  void _reset() {
    _search.clear();
    _filter.clear();
    _apply();
  }

  void _soon(String feature) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text('$feature belum tersedia')));

  @override
  Widget build(BuildContext context) {
    final all = _results;
    final perPage = int.parse(_applied['perPage'] ?? '10');
    final pages = max(1, (all.length / perPage).ceil());
    final start = (_page - 1) * perPage;
    final items = all.skip(start).take(perPage).toList();

    return Scaffold(
      backgroundColor: _bg,
      bottomNavigationBar: _bottomBar(),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          _header(all.length),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Text('Tidak ada pesanan yang cocok. Coba reset filter.',
                  textAlign: TextAlign.center),
            ),
          for (final job in items) _jobCard(job),
          if (items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  Text('${start + 1}–${start + items.length} dari ${all.length}'),
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton.outlined(
                      icon: const Icon(Icons.chevron_left),
                      onPressed: _page > 1 ? () => setState(() => _page--) : null,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: CircleAvatar(
                        backgroundColor: _navy,
                        foregroundColor: Colors.white,
                        child: Text('$_page'),
                      ),
                    ),
                    IconButton.outlined(
                      icon: const Icon(Icons.chevron_right),
                      onPressed: _page < pages ? () => setState(() => _page++) : null,
                    ),
                  ]),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _header(int total) {
    return Container(
      padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 16, 20, 16),
      decoration: const BoxDecoration(
        color: _navy,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
        image: DecorationImage(
          image: AssetImage('assets/images/plant.jpg'),
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(Color.fromARGB(136, 34, 100, 187), BlendMode.srcATop),
        ),
      ),
      child: Column(children: [
        Row(children: [
          _circle(Icons.chevron_left, () => Navigator.maybePop(context)),
          const SizedBox(width: 8),
          const Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text('Daftar Pesanan Pekerjaan',
                  style: TextStyle(
                      color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
                color: const Color(0xFFE02424), borderRadius: BorderRadius.circular(10)),
            child: Text('$total',
                style: const TextStyle(
                    color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 8),
          _circle(Icons.person_outline, () => _soon('Profil')),
        ]),
        const SizedBox(height: 14),
        TextField(
          controller: _search,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _apply(),
          decoration: InputDecoration(
            hintText: 'Cari pesanan pekerjaan..',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 10),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          _chip('status', 'Status', _statuses),
          _chip('priority', 'Prioritas', _priorities),
          _chip('class', 'Klasifikasi', _classifications),
          _chip('approval', 'Persetujuan', _approvals),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          _chip('perPage', 'Halaman', _perPages),
          const SizedBox(width: 8),
          Expanded(
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: _blue,
                visualDensity: VisualDensity.compact,
                textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              onPressed: _apply,
              icon: const Icon(Icons.filter_alt_outlined, size: 16),
              label: const Text('Terapkan Filter'),
            ),
          ),
          const SizedBox(width: 8),
          _chipButton('Reset', Colors.black54, _reset),
        ]),
      ]),
    );
  }

  Widget _circle(IconData icon, VoidCallback onTap) => IconButton.filled(
        style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: _ink),
        icon: Icon(icon),
        onPressed: onTap,
      );

  // Pop up sementara, menunggu desain
  Widget _chipButton(String text, Color color, VoidCallback onTap, {Widget? icon}) {
    return TextButton(
      style: TextButton.styleFrom(
        foregroundColor: Colors.white,
        backgroundColor: color,
        visualDensity: VisualDensity.compact,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        minimumSize: const Size(0, 34),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
      onPressed: onTap,
      child: Row(mainAxisSize: MainAxisSize.min, children: [Text(text), if (icon != null) icon]),
    );
  }

  Widget _chip(String key, String label, Map<String, String> options) {
    final value = _filter[key] ?? '';
    return _chipButton(
      label, // nama tetap, warna biru = filter aktif (supaya tidak melebar)
      value.isEmpty ? Colors.black54 : _blue,
      () async {
        FocusScope.of(context).unfocus();
        final kind = switch (key) {
          'status' => FilterKind.status,
          'priority' => FilterKind.priority,
          'class' => FilterKind.classification,
          'approval' => FilterKind.approval,
          _ => FilterKind.perPage,
        };
        final result = await showFilterSheet(context, kind,
            selected: value, total: _results.length);
        if (result != null && mounted) setState(() => _filter[key] = result);
      },
      icon: const Icon(Icons.keyboard_arrow_down, size: 14),
    );
  }

  Widget _jobCard(_Job j) {
    final done = j.status == 'completed';
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFE3F1FD),
        image: const DecorationImage(
          image: AssetImage('assets/images/header_bg.jpeg'),
          repeat: ImageRepeat.repeat,
        ),
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Text(j.number,
                style: const TextStyle(color: _navy, fontWeight: FontWeight.w700)),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: done ? const Color(0xFF0F7A55) : _blue,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(_statuses[j.status] ?? j.status,
                style: const TextStyle(
                    color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
          ),
        ]),
        const SizedBox(height: 10),
        Text(j.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        Row(children: [
          const Icon(Icons.location_on_outlined, size: 16, color: _navy),
          const SizedBox(width: 4),
          Expanded(child: Text(j.location)),
        ]),
        const SizedBox(height: 12),
        _info('Klasifikasi', _classifications[j.classification]!),
        _info('Persetujuan', _approvals[j.approval]!),
        _info('Prioritas', _priorities[j.priority]!),
        const Divider(color: _line),
        _pair(_info('Dibuat oleh', j.creator), _info('Jadwal', j.date)),
        _pair(_info('PJ Teknik', j.pj), _info('Teknisi', j.technician)),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: _navy,
                overlayColor: _blue,
                minimumSize: const Size.fromHeight(46),
              ),
              onPressed: () => Navigator.push(context, fadeRoute(JobOrderDetailPage())),
              child: const Text('Lihat detail'),
            ),
          ),
          const SizedBox(width: 8),
          _circle(done ? Icons.description_outlined : Icons.list,
              () => _soon(done ? 'Laporan' : 'Progres')),
        ]),
      ]),
    );
  }

  Widget _pair(Widget a, Widget b) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [Expanded(child: a), const SizedBox(width: 8), Expanded(child: b)],
      );

  Widget _info(String label, String value) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: _line),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontSize: 12)),
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        ]),
      );

  Widget _bottomBar() {
    Widget item(IconData icon, String label, VoidCallback onTap) => Expanded(
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, color: Colors.white, size: 20),
                Text(label, style: const TextStyle(color: Colors.white, fontSize: 11)),
              ]),
            ),
          ),
        );
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: Material(
          color: _navy,
          borderRadius: BorderRadius.circular(30),
          clipBehavior: Clip.antiAlias,
          child: Row(children: [
            item(Icons.home_outlined, 'Beranda',
                () => Navigator.popUntil(context, (r) => r.isFirst)),
            item(Icons.star_outline, 'Review', () => _soon('Review')),
            item(Icons.notifications_outlined, 'Notif', () => _soon('Notifikasi')),
            item(Icons.person_outline, 'Profil', () => _soon('Profil')),
          ]),
        ),
      ),
    );
  }
}