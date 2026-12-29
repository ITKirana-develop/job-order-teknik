import 'package:flutter/material.dart';

import 'filter_sheets.dart';
import 'my_job_order_detail_sheet.dart';
import '../../shared/widgets/pull_refresh.dart';

const _navy = Color(0xFF193A65);
const _primary = Color(0xFF0A93D1);
const _ink = Color(0xFF141413);
const _cream = Color(0xFFF3F0E8);
const _outline = Color(0xFFDFDCD3);
const _muted = Color(0xFF6B6B68);

const statusOptions = {
  'pending': 'Pending',
  'in_progress': 'In Progress',
  'completed': 'Completed',
  'cancelled': 'Cancelled',
};
const priorityOptions = {'1': 'Low', '2': 'Medium', '3': 'High', '4': 'Urgent'};

class JobOrderItem {
  final int id;
  final String number, title, location, classification, status;
  final String? flowStatus, primaryPj;
  final int priority;
  final List<String> pjs, technicians;
  final DateTime? startDate, endDate;
  final String description, createdBy;
  final List<Map<String, dynamic>> approvals;

  const JobOrderItem({
    required this.id,
    required this.number,
    required this.title,
    required this.location,
    required this.classification,
    required this.status,
    required this.priority,
    this.flowStatus,
    this.primaryPj,
    this.pjs = const [],
    this.technicians = const [],
    this.startDate,
    this.endDate,
    this.description = '',
    this.createdBy = 'Super Administrator',
    this.approvals = const [],
  });

  /// Bentuk JSON mengikuti model Laravel (relasi pjs & technicians).
  factory JobOrderItem.fromJson(Map<String, dynamic> j) {
    final pjs = (j['pjs'] as List? ?? []).cast<Map<String, dynamic>>();
    final primary = pjs.where((p) => p['pivot']?['is_primary'] == true || p['pivot']?['is_primary'] == 1);
    return JobOrderItem(
      id: j['id'],
      number: j['job_number'] ?? '-',
      title: j['title'] ?? '-',
      location: j['location'] ?? '-',
      classification: j['classification'] ?? '-',
      status: j['status'] ?? '',
      flowStatus: j['flow_status'],
      priority: int.tryParse('${j['priority']}') ?? 0,
      primaryPj: primary.isEmpty ? null : primary.first['full_name'],
      pjs: [for (final p in pjs) '${p['full_name']}'],
      technicians: [for (final t in (j['technicians'] as List? ?? [])) '${t['full_name']}'],
      startDate: DateTime.tryParse(j['start_date'] ?? ''),
      endDate: DateTime.tryParse(j['end_date'] ?? ''),
      description: j['description'] ?? '',
      createdBy: j['creator']?['full_name'] ?? 'Unknown',
      approvals: (j['approvals'] as List? ?? []).cast<Map<String, dynamic>>(),
    );
  }

  // Sama dengan $isOverdue di web
  bool get isOverdue =>
      endDate != null && endDate!.isBefore(DateTime.now()) && status != 'completed' && status != 'cancelled';
}

class JobOrderQuery {
  final String search;
  final String? status, priority, classification;
  final int page, perPage;
  const JobOrderQuery({this.search = '', this.status, this.priority, this.classification, this.page = 1, this.perPage = 10});

  bool get hasFilter => search.isNotEmpty || status != null || priority != null || classification != null;

  /// Parameter query yang sama dengan form web.
  Map<String, String> toParams() => {
        if (search.isNotEmpty) 'search': search,
        if (status != null) 'status': status!,
        if (priority != null) 'priority': priority!,
        if (classification != null) 'classification': classification!,
        'per_page': '$perPage',
        'page': '$page',
      };
}

class JobOrderResult {
  final List<JobOrderItem> items;
  final Map<String, String> classifications;
  /// total mengikuti filter; tiga angka lain dari semua JO buatan user (sama seperti web).
  final int total, pending, inProgress, completed;
  const JobOrderResult({
    required this.items,
    required this.classifications,
    required this.total,
    required this.pending,
    required this.inProgress,
    required this.completed,
  });
}

typedef JobOrderLoader = Future<JobOrderResult> Function(JobOrderQuery query);

class MyCreatedJobOrdersPage extends StatefulWidget {
  final String userName;
  final JobOrderLoader loader;
  final void Function(int jobOrderId)? onOpenDetail;
  final VoidCallback? onCreate, onProfile;
  final ValueChanged<int>? onNavTap; // 0 Beranda, 1 Review, 2 Notif, 3 Profil
  final Widget? bottomBar; // menu bawah bersama; kalau kosong pakai bawaan
  final ImageProvider? headerImage;
  final int? openDetailId; // setara session('openDetailModal')

  const MyCreatedJobOrdersPage({
    super.key,
    this.userName = 'Super Administrator',
    this.loader = dummyLoader,
    this.onOpenDetail,
    this.onCreate,
    this.onProfile,
    this.onNavTap,
    this.bottomBar,
    this.headerImage,
    this.openDetailId,
  });

  @override
  State<MyCreatedJobOrdersPage> createState() => _MyCreatedJobOrdersPageState();
}

class _MyCreatedJobOrdersPageState extends State<MyCreatedJobOrdersPage> {
  final _search = TextEditingController();
  JobOrderQuery _query = const JobOrderQuery();
  JobOrderResult? _data;
  bool _loading = true, _failed = false;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _load().then((_) {
      if (mounted && widget.openDetailId != null) _openDetail(widget.openDetailId!);
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// [diam] = true saat tarik-untuk-muat-ulang: daftar lama tetap tampil.
  Future<void> _load({bool diam = false}) async {
    final ticket = ++_request; // abaikan respons lama
    setState(() {
      if (!diam) _loading = true;
      _failed = false;
    });
    try {
      final result = await widget.loader(_query);
      if (!mounted || ticket != _request) return;
      setState(() {
        _data = result;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || ticket != _request) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  void _apply({String? status, String? priority, String? classification, int? perPage, int page = 1}) {
    // null = tidak diubah, '' = "Semua"
    String? pick(String? next, String? old) => next == null ? old : (next.isEmpty ? null : next);
    _query = JobOrderQuery(
      search: _search.text.trim(),
      status: pick(status, _query.status),
      priority: pick(priority, _query.priority),
      classification: pick(classification, _query.classification),
      perPage: perPage ?? _query.perPage,
      page: page,
    );
    _load();
  }

  void _clear() {
    _search.clear();
    _query = JobOrderQuery(perPage: _query.perPage);
    _load();
  }

  Future<void> _openFilter(FilterKind kind, String selected, ValueChanged<String> onPick) async {
    FocusScope.of(context).unfocus();
    final result = await showFilterSheet(context, kind, selected: selected, total: _data?.total ?? 0);
    if (result != null && mounted) onPick(result);
  }

  void _openDetail(int id) {
    final custom = widget.onOpenDetail;
    if (custom != null) return custom(id);
    final found = _data?.items.where((job) => job.id == id) ?? const <JobOrderItem>[];
    if (found.isNotEmpty) showMyJobOrderDetail(context, found.first);
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return Scaffold(
      backgroundColor: _cream,
      extendBody: true,
      bottomNavigationBar: widget.bottomBar ?? _bottomNav(),
      body: PullRefresh(
        onRefresh: () => _load(diam: true),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 170),
          children: [
            _header(),
            if (data != null) _stats(data),
            if (_loading)
              const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
            else if (_failed)
              _message('Data gagal dimuat. Periksa koneksi lalu coba lagi.', 'Coba lagi', _load)
            else if (data!.items.isEmpty)
              _query.hasFilter
                  ? _message('Tidak ada job order yang cocok.', 'Hapus filter', _clear)
                  : _message('Belum ada job order yang Anda buat', 'Buat Job Order Baru', widget.onCreate)
            else ...[
              for (final job in data.items) _card(job),
              _pagination(data),
            ],
          ],
        ),
      ),
    );
  }

  Widget _circle(IconData icon, VoidCallback? onTap, String label) => Material(
        color: Colors.white,
        shape: const CircleBorder(),
        child: IconButton(onPressed: onTap, tooltip: label, icon: Icon(icon, color: _ink)),
      );

  /// "Budi Santoso" menjadi "BS".
  String _inisial(String nama) => nama
      .trim()
      .split(RegExp(r'\s+'))
      .where((kata) => kata.isNotEmpty)
      .take(2)
      .map((kata) => kata[0].toUpperCase())
      .join();

  Widget _header() {
    return Container(
      decoration: BoxDecoration(
        color: _navy, // tampil kalau gambar belum ada
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
        image: DecorationImage(
          image: widget.headerImage ?? const AssetImage('assets/images/kirana.jpg'),
          fit: BoxFit.cover,
          colorFilter: const ColorFilter.mode(Color(0x99193A65), BlendMode.srcATop),
          onError: (_, __) {},
        ),
      ),
      padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 20, 20, 20),
      child: Column(children: [
        Row(children: [
          _circle(Icons.chevron_left, () => Navigator.maybePop(context), 'Kembali'),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('Job Order yang Saya Buat',
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
              ),
              Text('Dibuat oleh ${widget.userName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ]),
          ),
          const SizedBox(width: 12),
          // Tombol profil: inisial nama, sama seperti di Daftar Pesanan Pekerjaan.
          IconButton.filled(
            style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: _navy),
            tooltip: 'Profil',
            onPressed: widget.onProfile,
            icon: Text(_inisial(widget.userName),
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
          ),
        ]),
        const SizedBox(height: 16),
        TextField(
          controller: _search,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _apply(),
          decoration: InputDecoration(
            hintText: 'Search Job Order...',
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
            prefixIcon: Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
              child: IconButton.filled(
                style: IconButton.styleFrom(backgroundColor: _primary),
                onPressed: _apply,
                icon: const Icon(Icons.search, color: Colors.white),
              ),
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 12),
        Row(children: [
          _filter('Status', _query.status != null,
              () => _openFilter(FilterKind.status, _query.status ?? '', (v) => _apply(status: v))),
          const SizedBox(width: 6),
          _filter('Prioritas', _query.priority != null,
              () => _openFilter(FilterKind.priority, _query.priority ?? '', (v) => _apply(priority: v))),
          const SizedBox(width: 6),
          _filter('Klasifikasi', _query.classification != null,
              () => _openFilter(FilterKind.classification, _query.classification ?? '', (v) => _apply(classification: v))),
          const SizedBox(width: 6),
          _filter('Halaman', false,
              () => _openFilter(FilterKind.perPage, '${_query.perPage}', (v) => _apply(perPage: int.tryParse(v) ?? 10))),
        ]),
      ]),
    );
  }

  // Empat tombol berbagi lebar, jadi tidak ada yang terpotong
  Widget _filter(String label, bool active, VoidCallback onTap) {
    final fg = active ? Colors.white : _navy;
    return Expanded(
      child: Material(
        color: active ? _navy : Colors.white,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(children: [
                Text(label, style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600)),
                Icon(Icons.keyboard_arrow_down, size: 16, color: fg),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _stats(JobOrderResult d) {
    Widget box(String label, int n, Color bg, Color fg, Color number) => Expanded(
          child: Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(24)),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(label, style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 13)),
              Text('$n', style: TextStyle(color: number, fontWeight: FontWeight.w800, fontSize: 32)),
            ]),
          ),
        );
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(children: [
        Row(children: [
          box('Total', d.total, _ink, Colors.white, _primary),
          const SizedBox(width: 8),
          box('Pending', d.pending, _primary, _ink, _ink),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          box('Proses', d.inProgress, const Color(0xFFDDEEFF), const Color(0xFF0B4A8B), const Color(0xFF0B4A8B)),
          const SizedBox(width: 8),
          box('Completed', d.completed, const Color(0xFFDCF7E7), const Color(0xFF0F6B3E), const Color(0xFF0F6B3E)),
        ]),
      ]),
    );
  }

  Widget _pill(String text, Color bg, Color fg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
        child: Text(text, style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w700)),
      );

  Widget _info(String label, String value) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: _outline)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(color: _muted, fontSize: 13)),
            Text(value, style: const TextStyle(color: _ink, fontSize: 12, fontWeight: FontWeight.w700)),
          ]),
        ),
      );

  String _date(DateTime? d) => d == null
      ? 'Belum diatur'
      : '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Widget _card(JobOrderItem job) {
    final (prioBg, prioFg) = switch (job.priority) {
      4 => (const Color(0xFFFFE1E1), const Color(0xFFA51D1D)),
      3 => (const Color(0xFFFFE8D1), const Color(0xFF9A4D00)),
      2 => (const Color(0xFFD9F0FB), const Color(0xFF075F87)),
      _ => (const Color(0xFFEDEBE5), _muted),
    };
    final (label, note, step, bg, fg) = switch (job.status) {
      'pending' => ('Pending', 'Menunggu dikerjakan', 2, const Color(0xFFFFF0C2), const Color(0xFF7A5A00)),
      'in_progress' => ('Proses', 'Sedang ditangani', 3, const Color(0xFFDDEEFF), const Color(0xFF0B4A8B)),
      'waiting_sparepart' => ('Waiting Sparepart', 'Menunggu sparepart', 3, const Color(0xFFFFE8D1), const Color(0xFF9A4D00)),
      'completed' => ('Completed', 'Pekerjaan selesai', 4, const Color(0xFFDCF7E7), const Color(0xFF0F6B3E)),
      'cancelled' => ('Cancelled', 'Dibatalkan', 0, const Color(0xFFFFE1E1), const Color(0xFFA51D1D)),
      _ => ('Unknown', '-', 0, const Color(0xFFEDEBE5), _muted),
    };
    final pj = job.pjs.isEmpty
        ? 'Belum ditugaskan'
        : job.pjs.map((n) => n == job.primaryPj ? '$n ★' : n).join(', ');

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFE5F2FD),
        image: const DecorationImage(
          image: AssetImage('assets/images/header_bg.jpeg'),
          repeat: ImageRepeat.repeat,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: job.isOverdue ? const Color(0xFFFFC400) : _outline, width: job.isOverdue ? 2 : 1),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(job.number, style: const TextStyle(color: _muted, fontSize: 12, fontWeight: FontWeight.w700)),
          if (job.isOverdue) ...[const SizedBox(width: 8), _pill('Terlambat', const Color(0xFFFFC400), _ink)],
          const Spacer(),
          _pill(priorityOptions['${job.priority}'] ?? 'Unknown', prioBg, prioFg),
        ]),
        const SizedBox(height: 6),
        Text(job.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _ink, fontSize: 16, fontWeight: FontWeight.w700)),
        Row(children: [
          const Icon(Icons.location_on_outlined, size: 15, color: _muted),
          const SizedBox(width: 4),
          Expanded(child: Text(job.location, style: const TextStyle(color: _muted, fontSize: 13))),
        ]),
        const SizedBox(height: 6),
        _pill(job.classification, Colors.white, _ink),
        const SizedBox(height: 8),
        Row(children: [
          for (var i = 1; i <= 4; i++)
            Expanded(
              child: Container(
                height: 5,
                margin: EdgeInsets.only(right: i < 4 ? 6 : 0),
                decoration: BoxDecoration(
                  color: i < step || step == 4 ? _ink : (i == step ? _primary : _outline),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          _pill(label, bg, fg),
          const SizedBox(width: 8),
          Expanded(child: Text(job.flowStatus ?? note, textAlign: TextAlign.end, style: const TextStyle(color: _muted, fontSize: 13))),
        ]),
        const SizedBox(height: 8),
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _info('PJ Teknik', pj),
            const SizedBox(width: 8),
            _info('Teknisi', job.technicians.isEmpty ? 'Belum ditugaskan' : job.technicians.join(', ')),
          ]),
        ),
        const SizedBox(height: 6),
        Row(children: [_info('Mulai', _date(job.startDate)), const SizedBox(width: 8), _info('Selesai', _date(job.endDate))]),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: () => _openDetail(job.id),
          style: FilledButton.styleFrom(
            backgroundColor: _navy,
            minimumSize: const Size.fromHeight(42),
            padding: const EdgeInsets.fromLTRB(20, 0, 8, 0),
          ),
          child: const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Lihat detail', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            CircleAvatar(radius: 14, backgroundColor: Colors.white, child: Icon(Icons.visibility_outlined, size: 18, color: _navy)),
          ]),
        ),
      ]),
    );
  }

  Widget _pagination(JobOrderResult d) {
    final pages = (d.total / _query.perPage).ceil();
    final first = (_query.page - 1) * _query.perPage + 1;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.only(top: 10, right: 12),
          child: Text('$first-${first + d.items.length - 1} dari ${d.total}', style: const TextStyle(color: _muted, fontSize: 12)),
        ),
        Expanded(
          child: Wrap(alignment: WrapAlignment.end, spacing: 6, children: [
            if (pages > 1)
              for (var p = 1; p <= pages; p++)
                IconButton(
                  onPressed: p == _query.page ? () {} : () => _apply(page: p),
                  style: IconButton.styleFrom(backgroundColor: p == _query.page ? _navy : Colors.white),
                  icon: SizedBox.square(
                    dimension: 20,
                    child: Center(child: Text('$p', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p == _query.page ? Colors.white : _navy))),
                  ),
                ),
          ]),
        ),
      ]),
    );
  }

  Widget _message(String text, String action, VoidCallback? onTap) => Padding(
        padding: const EdgeInsets.all(32),
        child: Column(children: [
          const Icon(Icons.assignment_outlined, size: 40, color: _muted),
          const SizedBox(height: 8),
          Text(text, textAlign: TextAlign.center),
          if (onTap != null) TextButton(onPressed: onTap, child: Text(action)),
        ]),
      );

  Widget _bottomNav() {
    const items = [
      (Icons.home_outlined, 'Beranda'),
      (Icons.star_border, 'Review'),
      (Icons.notifications_none, 'Notif'),
      (Icons.person_outline, 'Profil'),
    ];
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        height: 60,
        child: Material(
          color: _navy,
          borderRadius: BorderRadius.circular(30),
          child: Row(children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(30),
                  onTap: () => widget.onNavTap?.call(i),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(items[i].$1, color: Colors.white, size: 20),
                    Text(items[i].$2, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

/// Data contoh untuk uji tampilan. Ganti dengan pemanggilan API Laravel.
Future<JobOrderResult> dummyLoader(JobOrderQuery q) async {
  final all = [
    JobOrderItem(id: 44, number: 'JO-000044', title: 'uji coba aps', location: 'Kantor', classification: 'Produksi', status: 'waiting_sparepart', priority: 2, description: 'uji testing', startDate: DateTime(2026, 12, 7)),
    JobOrderItem(id: 41, number: 'JO-000041', title: 'Maintenance - AMS.KFI.22.11.0131', location: 'Line 4.1', classification: 'Produksi', status: 'pending', priority: 2, technicians: const ['Super Admin', 'andaru'], startDate: DateTime(2026, 10, 5)),
    JobOrderItem(id: 5, number: 'JO-000005', title: 'fijregoierg', location: 'Outdoor', classification: 'electricity', status: 'in_progress', priority: 4, technicians: const ['PJ Technic'], startDate: DateTime(2026, 1, 22)),
  ];
  final text = q.search.toLowerCase();
  final found = all
      .where((j) =>
          '${j.number} ${j.title} ${j.location}'.toLowerCase().contains(text) &&
          (q.status == null || j.status == q.status) &&
          (q.priority == null || '${j.priority}' == q.priority) &&
          (q.classification == null || j.classification == q.classification))
      .toList();
  return JobOrderResult(
    items: found.skip((q.page - 1) * q.perPage).take(q.perPage).toList(),
    classifications: const {'Produksi': 'Produksi', 'electricity': 'electricity'},
    total: found.length,
    pending: 1,
    inProgress: 1,
    completed: 0,
  );
}