// Lokasi: lib/features/job_order/job_order_detail_loader.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'assign_sheets.dart';
import 'job_order_detail_page.dart';
import 'job_order_service.dart';
import 'progress_sheet.dart';

/// Mengambil data detail dulu, lalu menampilkan JobOrderDetailPage.
class JobOrderDetailLoader extends StatefulWidget {
  const JobOrderDetailLoader({super.key, required this.id});

  final int id;

  @override
  State<JobOrderDetailLoader> createState() => _JobOrderDetailLoaderState();
}

class _JobOrderDetailLoaderState extends State<JobOrderDetailLoader> {
  late Future<_Data> _data = _ambil();
  bool _mengirim = false;

  Future<_Data> _ambil() async {
    final service = JobOrderService.instance;
    final detail = await service.ambilDetail(widget.id);
    var hak = (
      setujui: false,
      tolak: false,
      pj: false,
      teknisi: false,
      progres: false,
    );
    try {
      hak = await service.ambilHak(detail.id, detail.number);
    } catch (_) {
      // Detail tetap tampil, hanya tanpa tombol keputusan.
    }
    return (
      detail: detail,
      setujui: hak.setujui,
      tolak: hak.tolak,
      pj: hak.pj,
      teknisi: hak.teknisi,
      progres: hak.progres,
    );
  }

  void _muatUlang() => setState(() {
        _data = _ambil();
      });

  /// Tarik untuk muat ulang: halaman lama tetap tampil selama mengambil data.
  Future<void> _segarkan() async {
    try {
      final baru = await _ambil();
      if (!mounted) return;
      setState(() {
        _data = SynchronousFuture(baru);
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal memuat ulang. $e')));
    }
  }

  Future<void> _tetapkan(JobOrderDetail d, {required bool teknisi}) async {
    final tersimpan = await bukaSheetTetapkan(context,
        id: d.id, nomor: d.number, judul: d.title, teknisi: teknisi);
    if (tersimpan && mounted) _muatUlang();
  }

  Future<void> _progres(JobOrderDetail d) async {
    final ok = await bukaSheetProgres(context,
        id: d.id, nomor: d.number, judul: d.title);
    if (ok && mounted) _muatUlang();
  }

  Future<void> _putuskan({required bool setuju}) async {
    final teks = await showDialog<String>(
      context: context,
      builder: (_) => _DialogKeputusan(setuju: setuju),
    );
    if (teks == null || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    setState(() => _mengirim = true);
    String pesan;
    try {
      final service = JobOrderService.instance;
      if (setuju) {
        await service.setujui(widget.id, teks);
        pesan = 'Job Order disetujui.';
      } else {
        await service.tolak(widget.id, teks);
        pesan = 'Job Order ditolak.';
      }
    } catch (e) {
      pesan = '$e';
    }
    if (!mounted) return;
    _mengirim = false;
    _muatUlang();
    messenger.showSnackBar(SnackBar(content: Text(pesan)));
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_Data>(
      future: _data,
      builder: (context, snapshot) {
        final selesai =
            !_mengirim && snapshot.connectionState == ConnectionState.done;
        final data = snapshot.data;
        if (selesai && !snapshot.hasError && data != null) {
          return JobOrderDetailPage(
            detail: data.detail,
            onRefresh: _segarkan,
            bisaTetapkanPj: data.pj,
            bisaTetapkanTeknisi: data.teknisi,
            bisaProgres: data.progres,
            onTetapkanPj: () => _tetapkan(data.detail, teknisi: false),
            onTetapkanTeknisi: () => _tetapkan(data.detail, teknisi: true),
            onProgres: () => _progres(data.detail),
            onApprove: data.setujui ? () => _putuskan(setuju: true) : null,
            onReject: data.tolak ? () => _putuskan(setuju: false) : null,
          );
        }
        return Scaffold(
          backgroundColor: AppColors.warmConcrete,
          appBar: AppBar(title: const Text('Detail Job Order')),
          body: Center(
            child: !selesai
                ? const CircularProgressIndicator()
                : Column(mainAxisSize: MainAxisSize.min, children: [
                    Text('${snapshot.error}', textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _muatUlang,
                      child: const Text('Coba lagi'),
                    ),
                  ]),
          ),
        );
      },
    );
  }
}

typedef _Data = ({
  JobOrderDetail detail,
  bool setujui,
  bool tolak,
  bool pj,
  bool teknisi,
  bool progres,
});

/// Konfirmasi: catatan opsional saat setuju, alasan wajib saat tolak.
class _DialogKeputusan extends StatefulWidget {
  const _DialogKeputusan({required this.setuju});

  final bool setuju;

  @override
  State<_DialogKeputusan> createState() => _DialogKeputusanState();
}

class _DialogKeputusanState extends State<_DialogKeputusan> {
  final _teks = TextEditingController();

  @override
  void dispose() {
    _teks.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bolehKirim = widget.setuju || _teks.text.trim().isNotEmpty;
    return AlertDialog(
      title: Text(widget.setuju ? 'Setujui Job Order?' : 'Tolak Job Order?'),
      content: TextField(
        controller: _teks,
        maxLength: 500,
        maxLines: 3,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          labelText: widget.setuju ? 'Catatan (opsional)' : 'Alasan (wajib)',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: bolehKirim
              ? () => Navigator.pop(context, _teks.text.trim())
              : null,
          child: Text(widget.setuju ? 'Setujui' : 'Tolak'),
        ),
      ],
    );
  }
}