// lib/features/job_order/job_order_detail_page.dart
import 'package:dio/dio.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/widgets/pull_refresh.dart';

// ===================== MODEL & DATA =====================
// Model detail Job Order. Bentuk JSON mengikuti respons web:
// GET /user/job-orders/{id}/detail  (TechJobOrderController::getJobOrderDetail)

const _bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

String? formatTanggal(DateTime? d) =>
    d == null ? null : '${d.day.toString().padLeft(2, '0')} ${_bulan[d.month - 1]} ${d.year}';

const priorityLabels = {1: 'Rendah', 2: 'Sedang', 3: 'Tinggi', 4: 'Mendesak'};
const statusLabels = {
  'draft': 'Draft',
  'pending': 'Pending',
  'in_progress': 'In Progress',
  'waiting_sparepart': 'Waiting Sparepart',
  'completed': 'Selesai',
  'cancelled': 'Dibatalkan',
};

class JobOrderPj {
  const JobOrderPj({required this.name, this.role = '', this.isPrimary = false, this.assignedAt});
  final String name, role;
  final bool isPrimary;
  final String? assignedAt;

  factory JobOrderPj.fromJson(Map<String, dynamic> j) => JobOrderPj(
        name: '${j['full_name'] ?? '-'}',
        role: '${j['role_name'] ?? ''}',
        isPrimary: j['is_primary'] == true || j['is_primary'] == 1,
        assignedAt: j['assigned_at']?.toString(),
      );
}

class JobOrderApproval {
  const JobOrderApproval({required this.name, required this.role, required this.status, this.notes, this.at});
  final String name, role, status;
  final String? notes, at;

  factory JobOrderApproval.fromJson(Map<String, dynamic> j) => JobOrderApproval(
        name: '${j['approver_name'] ?? '-'}',
        role: '${j['approver_role'] ?? ''}',
        status: '${j['status'] ?? ''}',
        notes: j['notes']?.toString(),
        at: j['approved_at']?.toString(),
      );
}

class JobOrderDetail {
  const JobOrderDetail({
    required this.id,
    required this.number,
    required this.title,
    this.description,
    this.location,
    this.classification,
    this.division,
    this.subArea,
    this.startDate,
    this.endDate,
    this.createdAt,
    this.completedAt,
    this.priority = 2,
    this.status = 'pending',
    this.flowStatus = 'created',
    this.approvalStatus = 'draft',
    this.creatorName,
    this.creatorRole,
    this.pjs = const [],
    this.technicianNames,
    this.initialPhotoUrl,
    this.completedPhotoUrl,
    this.isOverdue = false,
    this.approvals = const [],
  });

  final int id;
  final String number, title;
  final String? description, location, classification, division, subArea;
  final DateTime? startDate, endDate, createdAt, completedAt;
  final int priority;
  final String status, flowStatus, approvalStatus;
  final String? creatorName, creatorRole, technicianNames;
  final List<JobOrderPj> pjs;
  final String? initialPhotoUrl, completedPhotoUrl;
  final bool isOverdue;
  final List<JobOrderApproval> approvals;

  bool get hasPj => pjs.isNotEmpty;
  bool get hasTechnician => (technicianNames ?? '').trim().isNotEmpty;

  /// Dari respons penuh (kunci `jobOrder`, `pjs`, dst).
  factory JobOrderDetail.fromResponse(Map<String, dynamic> r) {
    final j = Map<String, dynamic>.from(r['jobOrder'] as Map);
    DateTime? d(dynamic v) => v == null ? null : DateTime.tryParse('$v')?.toLocal();
    final sub = j['sub_area'] as Map?;
    return JobOrderDetail(
      id: int.tryParse('${j['id']}') ?? 0,
      number: '${j['job_number'] ?? '-'}',
      title: '${j['title'] ?? '-'}',
      description: j['description']?.toString(),
      location: j['location']?.toString(),
      classification: j['classification']?.toString(),
      division: (j['division'] as Map?)?['name']?.toString(),
      subArea: sub == null ? null : '${sub['name']} (${sub['code']})',
      startDate: d(j['start_date']),
      endDate: d(j['end_date']),
      createdAt: d(j['created_at']),
      completedAt: d(j['completed_at']),
      priority: int.tryParse('${j['priority']}') ?? 2,
      status: '${j['status'] ?? 'pending'}',
      flowStatus: '${j['flow_status'] ?? 'created'}',
      approvalStatus: '${j['approval_status'] ?? 'draft'}',
      creatorName: (j['creator'] as Map?)?['full_name']?.toString(),
      creatorRole: ((j['creator'] as Map?)?['role'] as Map?)?['name']?.toString(),
      pjs: [for (final p in (r['pjs'] as List? ?? [])) JobOrderPj.fromJson(Map<String, dynamic>.from(p))],
      technicianNames: r['technician_names']?.toString(),
      initialPhotoUrl: r['initial_attachment_url']?.toString(),
      completedPhotoUrl: r['completed_attachment_url']?.toString(),
      isOverdue: r['is_overdue'] == true,
      approvals: [
        for (final a in (r['approvals'] as List? ?? [])) JobOrderApproval.fromJson(Map<String, dynamic>.from(a))
      ],
    );
  }
}

// TODO: hapus setelah API siap. Isinya sama dengan JO-000043 di web.
final sampleDetail = JobOrderDetail.fromResponse({
  'jobOrder': {
    'id': 43,
    'job_number': 'JO-000043',
    'title': 'Aku test job order',
    'description': 'ini test job ordernya',
    'location': 'Produksi, CSR',
    'classification': 'forklift',
    'division': {'name': 'Production'},
    'sub_area': {'name': 'CSR', 'code': 'CSR'},
    'start_date': '2026-10-30',
    'end_date': null,
    'created_at': '2026-10-30T08:00:00',
    'priority': 2,
    'status': 'pending',
    'flow_status': 'created',
    'approval_status': 'approved',
    'creator': {'full_name': 'Pj Sarpras test'},
  },
  'pjs': [],
  'technician_names': null,
  'initial_attachment_url': 'assets/images/plant.jpg', // contoh saja
  'completed_attachment_url': null,
  'approvals': [
    {'approver_name': 'Pengguna uji HRD', 'approver_role': 'Divisi Staf', 'status': 'approved',
      'approved_at': '2026-10-30T11:00:00'},
    {'approver_name': 'Tes Pj Sarpras', 'approver_role': 'PJ-Prod', 'status': 'approved_by_spv',
      'approved_at': '2026-10-30T10:46:00',
      'notes': 'Level SPV dilalui: pembuat adalah PJ departemen Sarpras (langsung ke Staf).'},
  ],
});

// ===================== TAMPILAN =====================
const _flowLabels = {
  'created': 'CREATED',
  'waiting_approval': 'MENUNGGU APPROVAL',
  'assigned_to_pj': 'DITUGASKAN KE PJ',
  'assigned_to_tech': 'DITUGASKAN KE TEKNISI',
  'in_progress': 'DIKERJAKAN',
  'completed': 'SELESAI',
};

/// Halaman Detail Job Order.
/// Beri [detail] dari API; kalau null, sementara pakai [sampleDetail].
class JobOrderDetailPage extends StatelessWidget {
  JobOrderDetailPage({
    super.key,
    JobOrderDetail? detail,
    this.onApprove,
    this.onReject,
    this.onTetapkanPj,
    this.onTetapkanTeknisi,
    this.onProgres,
    this.onRefresh,
    this.bisaTetapkanPj = false,
    this.bisaTetapkanTeknisi = false,
    this.bisaProgres = false,
  })
      : detail = detail ?? sampleDetail;

  final JobOrderDetail detail;

  /// Dipanggil saat halaman ditarik ke bawah.
  final Future<void> Function()? onRefresh;

  /// Diisi hanya jika user berhak; kalau null, tombolnya tidak tampil.
  final VoidCallback? onApprove, onReject;
  final VoidCallback? onTetapkanPj, onTetapkanTeknisi, onProgres;

  /// Hak akses, mengikuti tombol di halaman web.
  final bool bisaTetapkanPj, bisaTetapkanTeknisi, bisaProgres;

  void _soon(BuildContext c, String fitur) => ScaffoldMessenger.of(c)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text('$fitur belum tersedia')));

  /// Aksi utama di bawah. Null berarti user tidak berhak.
  ({String label, IconData icon, String fitur})? get _action {
    if (bisaTetapkanPj) {
      return (label: 'Tetapkan PJ Teknik', icon: Icons.person_add_alt_1, fitur: 'Tetapkan PJ');
    }
    if (bisaTetapkanTeknisi) {
      return (label: 'Tetapkan Teknisi', icon: Icons.engineering_outlined, fitur: 'Tetapkan Teknisi');
    }
    if (bisaProgres) {
      return (label: 'Update Progres', icon: Icons.checklist_rounded, fitur: 'Update Progres');
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final d = detail;
    final action = _action;
    return Scaffold(
      backgroundColor: AppColors.warmConcrete,
      body: Column(children: [
        _topBar(context),
        Expanded(
          // Latar biru bermotif di bawah kartu, sama seperti halaman Profil.
          child: DecoratedBox(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/images/header_bg.jpeg'),
                repeat: ImageRepeat.repeat,
              ),
            ),
            child: PullRefresh(
              onRefresh: onRefresh ?? () async {},
              child: ListView(
                padding: EdgeInsets.fromLTRB(20, 16, 20, 24 + MediaQuery.paddingOf(context).bottom),
                children: [
                  _hero(d),
                  const SizedBox(height: 12),
                  _statusRow(d),
                  _card('Lokasi & klasifikasi', [
                    _grid([
                      _field('Lokasi', d.location),
                      _field('Klasifikasi', null, child: _classChip(d.classification)),
                      _field('Divisi', d.division ?? 'Belum ditentukan'),
                      _field('Sub-area', d.subArea),
                    ]),
                  ]),
                  _card('Jadwal', [
                    _grid([
                      _field('Tanggal Mulai', formatTanggal(d.startDate) ?? 'Belum ditentukan'),
                      _field('Selesai', formatTanggal(d.endDate) ?? 'Belum ditentukan'),
                      _field('Dibuat', formatTanggal(d.createdAt)),
                    ]),
                  ]),
                  _card('Penugasan', [
                    _field('Dibuat oleh', d.creatorName, sub: d.creatorRole),
                    const SizedBox(height: 12),
                    _label('PJ Teknik'),
                    const SizedBox(height: 4),
                    if (d.hasPj)
                      for (final p in d.pjs)
                        _person(p.name, p.isPrimary,
                            [p.role, if (p.assignedAt != null) 'Ditugaskan ${_waktu(p.assignedAt!)}'])
                    else
                      _empty('Belum ada PJ'),
                    const SizedBox(height: 12),
                    _label('Teknisi'),
                    const SizedBox(height: 4),
                    if (d.hasTechnician)
                      for (final n in d.technicianNames!.split(',')) _person(n.trim(), false, const [])
                    else
                      _empty('Belum ada teknisi'),
                  ]),
                  if (d.initialPhotoUrl != null)
                    _photoCard(context, 'Foto awal (Before)', d.initialPhotoUrl!),
                  if (d.completedPhotoUrl != null)
                    _photoCard(context, 'Foto selesai (After)', d.completedPhotoUrl!,
                        note: d.completedAt == null ? null : 'Selesai ${formatTanggal(d.completedAt)}'),
                  if (d.approvals.isNotEmpty) _approvalCard(d),
                  if (action != null) _actionButton(context, action.label, action.icon, action.fitur,
                      onTap: switch (action.fitur) {
                        'Tetapkan PJ' => onTetapkanPj,
                        'Tetapkan Teknisi' => onTetapkanTeknisi,
                        _ => onProgres,
                      }),
                  if (onApprove != null)
                    _actionButton(context, 'Setujui', Icons.check_rounded, '', onTap: onApprove),
                  if (onReject != null)
                    _actionButton(context, 'Tolak', Icons.close_rounded, '',
                        onTap: onReject, color: AppColors.error),
                ],
              ),
            ),
          ),
        ),
      ]),
    );
  }

  TextStyle _ts(double size, [FontWeight w = FontWeight.w500, Color c = AppColors.ink]) =>
      TextStyle(fontSize: size, fontWeight: w, color: c, height: 1.35);

  String _waktu(String raw) {
    final d = DateTime.tryParse(raw)?.toLocal();
    if (d == null) return raw;
    String dua(int n) => n.toString().padLeft(2, '0');
    return '${dua(d.day)}/${dua(d.month)}/${d.year} ${dua(d.hour)}:${dua(d.minute)}';
  }

  Widget _actionButton(BuildContext context, String label, IconData icon, String fitur,
          {VoidCallback? onTap, Color color = AppColors.navy}) =>
      Padding(
        padding: const EdgeInsets.only(top: 24),
        child: Material(
          color: color,
          elevation: 6,
          borderRadius: BorderRadius.circular(30),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap ?? () => _soon(context, fitur),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 10, 10, 10),
              child: Row(children: [
                Expanded(child: Text(label, style: _ts(15, FontWeight.w700, Colors.white))),
                CircleAvatar(
                  radius: 20,
                  backgroundColor: Colors.white,
                  child: Icon(icon, color: color, size: 20),
                ),
              ]),
            ),
          ),
        ),
      );

  // ---------- bagian atas ----------
  Widget _topBar(BuildContext context) => Container(
        width: double.infinity,
        color: AppColors.blue,
        padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 16, 20, 16),
        child: Row(children: [
          IconButton.filled(
            style: IconButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.ink,
              fixedSize: const Size(44, 44),
            ),
            icon: const Icon(Icons.chevron_left),
            onPressed: () => Navigator.maybePop(context),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text('Detail Job Order', style: _ts(20, FontWeight.w700))),
        ]),
      );

  Widget _hero(JobOrderDetail d) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.navy,
          borderRadius: BorderRadius.circular(28),
          boxShadow: const [
            BoxShadow(color: Color(0x2E141413), blurRadius: 28, offset: Offset(0, 12), spreadRadius: -8),
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            _chip(d.number, AppColors.blue, Colors.white),
            if (d.isOverdue) ...[
              const SizedBox(width: 6),
              _chip('Terlambat', AppColors.error, Colors.white),
            ],
            const Spacer(),
            _chip(statusLabels[d.status] ?? d.status, const Color(0x26FFFFFF), Colors.white),
          ]),
          const SizedBox(height: 14),
          Text(d.title, style: _ts(18, FontWeight.w700, Colors.white)),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.blue, borderRadius: BorderRadius.circular(24)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Deskripsi', style: _ts(13, FontWeight.w500, Colors.white)),
              const SizedBox(height: 4),
              Text((d.description ?? '').isEmpty ? 'Tidak ada deskripsi' : d.description!,
                  style: _ts(15, FontWeight.w500, Colors.white)),
            ]),
          ),
        ]),
      );

  Widget _statusRow(JobOrderDetail d) {
    Widget box(String label, Widget chip) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: _cardDeco(),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _label(label),
              const SizedBox(height: 8),
              chip,
            ]),
          ),
        );
    final pr = _priorityColors(d.priority);
    final st = _statusColors(d.status);
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        box('Prioritas', _chip(priorityLabels[d.priority] ?? '-', pr.$1, pr.$2)),
        const SizedBox(width: 10),
        box('Status', _chip(statusLabels[d.status] ?? d.status, st.$1, st.$2)),
        const SizedBox(width: 10),
        box('Alur', _chip(_flowLabels[d.flowStatus] ?? d.flowStatus.toUpperCase(),
            AppColors.softGray, AppColors.ink)),
      ]),
    );
  }

  // ---------- kartu ----------
  BoxDecoration _cardDeco() => BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.outline),
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(color: Color(0x0D141413), blurRadius: 18, offset: Offset(0, 6), spreadRadius: -6),
        ],
      );

  Widget _card(String title, List<Widget> children, {IconData? icon}) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(20),
        decoration: _cardDeco(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: AppColors.blue),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Text(title,
                  style: _ts(16, FontWeight.w700, icon == null ? AppColors.ink : AppColors.navy)),
            ),
          ]),
          const SizedBox(height: 14),
          ...children,
        ]),
      );

  Widget _grid(List<Widget> items) => LayoutBuilder(builder: (_, c) {
        final w = (c.maxWidth - 16) / 2;
        return Wrap(spacing: 16, runSpacing: 12, children: [
          for (final i in items) SizedBox(width: w, child: i),
        ]);
      });

  Widget _label(String t) => Text(t, style: _ts(13, FontWeight.w500, AppColors.inkMuted));

  Widget _field(String label, String? value, {Widget? child, String? sub}) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _label(label),
        const SizedBox(height: 2),
        child ?? Text((value ?? '').isEmpty ? '-' : value!, style: _ts(12, FontWeight.w700)),
        if ((sub ?? '').isNotEmpty) Text(sub!, style: _ts(11, FontWeight.w500, AppColors.inkMuted)),
      ]);

  Widget _empty(String t) => CustomPaint(
        painter: const _DashedPill(AppColors.outlineStrong),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Text(t, style: _ts(13, FontWeight.w500, AppColors.inkMuted)),
        ),
      );

  Widget _person(String name, bool primary, List<String> sub) {
    final s = sub.where((e) => e.isNotEmpty).join(' • ');
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(color: AppColors.warmConcrete, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Flexible(child: Text(name, style: _ts(12, FontWeight.w700))),
          if (primary) const Padding(
            padding: EdgeInsets.only(left: 4),
            child: Icon(Icons.star_rounded, size: 16, color: AppColors.yellow),
          ),
        ]),
        if (s.isNotEmpty) Text(s, style: _ts(11, FontWeight.w500, AppColors.inkMuted)),
      ]),
    );
  }

  // Foto diambil lewat route unduh Laravel supaya sesi login ikut terkirim.
  String _pathFoto(String url) {
    final tipe = url == detail.completedPhotoUrl ? 'completed' : 'initial';
    return '/user/job-orders/${detail.id}/download-photo/$tipe';
  }

  Future<void> _unduh(BuildContext context, String url) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final bytes = await _ambilFoto(_pathFoto(url));
      final ext = Uri.parse(url).path.split('.').last.toLowerCase();
      final png = ext == 'png', gif = ext == 'gif';
      final nama = '${detail.number}-'
          '${url == detail.completedPhotoUrl ? 'after' : 'before'}';
      final ekstensi = png || gif ? ext : 'jpg';
      final mime = png
          ? MimeType.png
          : gif
              ? MimeType.gif
              : MimeType.jpeg;
      if (kIsWeb) {
        await FileSaver.instance.saveFile(
            name: nama, bytes: bytes, fileExtension: ekstensi, mimeType: mime);
      } else {
        // Android: user memilih sendiri lokasi simpan.
        await FileSaver.instance.saveAs(
            name: nama, bytes: bytes, fileExtension: ekstensi, mimeType: mime);
      }
    } catch (_) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Gagal mengunduh foto.')));
    }
  }

  Widget _image(String url, {BoxFit? fit}) {
    Widget rusak(BuildContext _, Object __, StackTrace? ___) =>
        const Center(child: Icon(Icons.broken_image_outlined, color: AppColors.inkMuted));
    return url.startsWith('assets/')
        ? Image.asset(url, fit: fit, errorBuilder: rusak)
        : _FotoServer(
            path: _pathFoto(url), fit: fit, errorBuilder: rusak);
  }

  Widget _photoCard(BuildContext context, String title, String url, {String? note}) => _card(title, [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: SizedBox(height: 176, width: double.infinity, child: _image(url, fit: BoxFit.cover)),
        ),
        if (note != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(note, style: _ts(12, FontWeight.w500, AppColors.inkMuted)),
          ),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: _outlineBtn(Icons.open_in_new, 'Ukuran penuh', () => _fullSize(context, url))),
          const SizedBox(width: 10),
          Expanded(child: _outlineBtn(Icons.download_outlined, 'Unduh', () => _unduh(context, url))),
        ]),
      ]);

  Widget _outlineBtn(IconData i, String t, VoidCallback f) => OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          side: const BorderSide(color: AppColors.outlineStrong),
          shape: const StadiumBorder(),
          minimumSize: const Size.fromHeight(44),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
        onPressed: f,
        icon: Icon(i, size: 16),
        label: Text(t, maxLines: 1, overflow: TextOverflow.ellipsis),
      );

  void _fullSize(BuildContext context, String url) => showDialog<void>(
        context: context,
        builder: (_) => Dialog.fullscreen(
          backgroundColor: Colors.black,
          child: Stack(children: [
            Center(child: InteractiveViewer(child: _image(url))),
            Positioned(
              top: MediaQuery.paddingOf(context).top + 8,
              right: 8,
              child: IconButton(
                color: Colors.white,
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ]),
        ),
      );

  Widget _approvalCard(JobOrderDetail d) => _card('Riwayat Persetujuan', icon: Icons.assignment_turned_in_outlined, [
        for (final a in d.approvals)
          Container(
            width: double.infinity,
            margin: EdgeInsets.only(bottom: a == d.approvals.last ? 0 : 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.outline),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: Text(a.name, style: _ts(12, FontWeight.w700))),
                const SizedBox(width: 8),
                _chip(_approvalText(a.status), _approvalColors(a.status).$1, _approvalColors(a.status).$2),
              ]),
              const SizedBox(height: 6),
              Wrap(alignment: WrapAlignment.spaceBetween, spacing: 8, children: [
                Text(a.role, style: _ts(13, FontWeight.w500, AppColors.inkMuted)),
                if (a.at != null) Text(_waktu(a.at!), style: _ts(13, FontWeight.w500, AppColors.inkMuted)),
              ]),
              const SizedBox(height: 6),
              Text((a.notes ?? '').isEmpty ? 'Tidak ada catatan' : a.notes!,
                  style: _ts(13, FontWeight.w500,
                      (a.notes ?? '').isEmpty ? AppColors.inkMuted : AppColors.inkStrong)),
            ]),
          ),
      ]);

  String _approvalText(String s) => switch (s) {
        'approved' => 'disetujui',
        'approved_by_spv' => 'disetujui oleh spv',
        'rejected' => 'ditolak',
        _ => s.replaceAll('_', ' '),
      };

  // ---------- chip & warna ----------
  Widget _chip(String t, Color bg, Color fg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
        child: Text(t, style: _ts(12, FontWeight.w700, fg)),
      );

  Widget _classChip(String? c) {
    final (bg, fg) = switch (c) {
      'forklift' => (AppColors.done, Colors.white),
      'electricity' => (AppColors.blue, Colors.white),
      'Sipil' => (AppColors.inkStrong, Colors.white),
      'WTP-WWTP' => (AppColors.error, Colors.white),
      'Workshop' => (AppColors.softGray, AppColors.ink),
      'Mayekawa-CSR-CHILL-AC' => (AppColors.yellow, AppColors.ink),
      'IQF-ABF-CPF-ICE FLAKE' => (AppColors.softCyan, AppColors.softCyanInk),
      _ => (AppColors.inkMuted, Colors.white),
    };
    final label = c == null ? '-' : (c == 'forklift' ? 'Forklift' : c == 'electricity' ? 'Electricity' : c);
    return Align(alignment: Alignment.centerLeft, child: _chip(label, bg, fg));
  }

  (Color, Color) _priorityColors(int p) => switch (p) {
        1 => (AppColors.softGray, AppColors.softGrayInk),
        2 => (AppColors.softBlue, AppColors.softBlueInk),
        3 => (AppColors.softOrange, AppColors.softOrangeInk),
        _ => (AppColors.softRed, AppColors.softRedInk),
      };

  (Color, Color) _statusColors(String s) => switch (s) {
        'completed' => (AppColors.done, Colors.white),
        'cancelled' => (AppColors.error, Colors.white),
        'waiting_sparepart' => (AppColors.softCyan, AppColors.softCyanInk),
        _ => (AppColors.blue, Colors.white),
      };

  (Color, Color) _approvalColors(String s) => switch (s) {
        'approved' => (AppColors.done, Colors.white),
        'approved_by_spv' => (AppColors.blue, Colors.white),
        'rejected' => (AppColors.softRed, AppColors.softRedInk),
        _ => (AppColors.softGray, AppColors.softGrayInk),
      };
}

/// Garis putus-putus untuk "Belum ada PJ / teknisi".
Future<Uint8List> _ambilFoto(String path) async {
  final res = await ApiClient.instance.dio.get<List<int>>(
    path,
    options: Options(
        responseType: ResponseType.bytes, headers: {'Accept': 'image/*'}),
  );
  return Uint8List.fromList(res.data!);
}

class _FotoServer extends StatefulWidget {
  const _FotoServer(
      {required this.path, required this.errorBuilder, this.fit});
  final String path;
  final BoxFit? fit;
  final ImageErrorWidgetBuilder errorBuilder;

  @override
  State<_FotoServer> createState() => _FotoServerState();
}

class _FotoServerState extends State<_FotoServer> {
  late final Future<Uint8List> _bytes = _ambilFoto(widget.path);

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
        future: _bytes,
        builder: (context, s) {
          if (s.hasError) {
            return widget.errorBuilder(context, s.error!, s.stackTrace);
          }
          if (!s.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return Image.memory(s.data!,
              fit: widget.fit, errorBuilder: widget.errorBuilder);
        },
      );
}

class _DashedPill extends CustomPainter {
  const _DashedPill(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(size.height / 2)));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke;
    for (final m in path.computeMetrics()) {
      for (double x = 0; x < m.length; x += 7) {
        canvas.drawPath(m.extractPath(x, x + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedPill old) => old.color != color;
}