import 'package:flutter/material.dart';

import 'my_created_job_orders_page.dart';

const _navy = Color(0xFF1B3A6B);
const _ink = Color(0xFF0F2347);
const _muted = Color(0xFF5E6B7C);
const _pale = Color(0xFFDCEEFA);
const _rest = Color(0xFFCBD7E4);
const _line = Color(0xFFDFDCD3);

Future<void> showMyJobOrderDetail(BuildContext context, JobOrderItem job) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      barrierColor: const Color(0x80141413),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (_) => _Detail(job),
    );

class _Detail extends StatelessWidget {
  const _Detail(this.job);
  final JobOrderItem job;

  String _date(DateTime? d) {
    if (d == null) return 'Belum diatur';
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    return '${d.day.toString().padLeft(2, '0')} ${months[d.month - 1]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final (status, color, step) = switch (job.status) {
      'pending' => ('Pending', const Color(0xFF9A6B00), 2),
      'in_progress' => ('Proses', const Color(0xFF0874B0), 3),
      'waiting_sparepart' => ('Menunggu sparepart', const Color(0xFFB85A14), 3),
      'completed' => ('Selesai', const Color(0xFF0F7A4F), 4),
      'cancelled' => ('Dibatalkan', const Color(0xFFBA1A1A), 0),
      _ => ('Unknown', _muted, 0),
    };
    const steps = ['Dibuat', 'Pending', 'Proses', 'Selesai'];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(color: _rest, borderRadius: BorderRadius.circular(4)),
          ),
        ),
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          _pill(job.number, const Color(0xFF0874B0)),
          IconButton(
            tooltip: 'Tutup',
            style: IconButton.styleFrom(backgroundColor: _pale, foregroundColor: _ink),
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
          ),
        ]),
        const SizedBox(height: 8),
        Text(job.title, style: const TextStyle(color: _ink, fontSize: 24, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Align(alignment: Alignment.centerLeft, child: _pill(status, color)),
        const SizedBox(height: 16),
        Row(children: [
          for (var i = 1; i <= 4; i++)
            Expanded(
              child: Container(
                height: 6,
                margin: EdgeInsets.only(right: i < 4 ? 6 : 0),
                decoration: BoxDecoration(
                  color: i < step || step == 4 ? _navy : (i == step ? const Color(0xFF0A8FD6) : _rest),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 6),
        Row(children: [
          for (var i = 0; i < 4; i++)
            Expanded(
              child: Text(steps[i],
                  textAlign: i == 0 ? TextAlign.left : (i == 3 ? TextAlign.right : TextAlign.center),
                  style: const TextStyle(color: _muted, fontSize: 11)),
            ),
        ]),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: _pale, borderRadius: BorderRadius.circular(16)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Deskripsi', style: TextStyle(color: _muted, fontSize: 13)),
            const SizedBox(height: 4),
            Text(job.description.isEmpty ? '-' : job.description,
                style: const TextStyle(color: _ink, fontSize: 14, fontWeight: FontWeight.w500)),
          ]),
        ),
        _title('Informasi dasar'),
        _row('Nomor job order', job.number),
        _row('Lokasi', job.location),
        _row('Status', status, last: true),
        _title('Penugasan & jadwal'),
        _row('Dibuat oleh', job.createdBy),
        _row('Tanggal Mulai', _date(job.startDate)),
        _row('Tanggal Selesai', _date(job.endDate), last: true),
        // Seperti web: riwayat persetujuan hanya tampil kalau ada datanya
        if (job.approvals.isNotEmpty) ...[
          _title('Riwayat persetujuan'),
          for (final a in job.approvals)
            _row('${a['approver_name']} (${a['approver_role']})\n${a['notes'] ?? 'Tanpa catatan'}',
                '${a['status']}'.replaceAll('_', ' ')),
        ],
        const SizedBox(height: 16),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: _navy, minimumSize: const Size.fromHeight(48)),
          onPressed: () => Navigator.pop(context),
          child: const Text('Tutup', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }

  Widget _pill(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(30)),
        child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
      );

  Widget _title(String text) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 4),
        child: Text(text, style: const TextStyle(color: _ink, fontSize: 15, fontWeight: FontWeight.w700)),
      );

  Widget _row(String label, String value, {bool last = false}) => Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(border: last ? null : const Border(bottom: BorderSide(color: _line))),
        child: Row(children: [
          Expanded(child: Text(label, style: const TextStyle(color: _muted, fontSize: 13))),
          const SizedBox(width: 12),
          Flexible(
            child: Text(value,
                textAlign: TextAlign.end,
                style: const TextStyle(color: _ink, fontSize: 12, fontWeight: FontWeight.w700)),
          ),
        ]),
      );
}
