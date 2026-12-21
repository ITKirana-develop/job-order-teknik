// lib/features/job_order/progress_sheet.dart
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/network/api_client.dart';
import 'job_order_service.dart';

const _navy = Color(0xFF193A65);
const _bg = Color(0xFFF3F0E8);
const _line = Color(0xFFDFDCD3);

const _status = {
  'pending': 'Pending',
  'in_progress': 'In Progress',
  'waiting_sparepart': 'Progress, Waiting Sparepart',
  'completed': 'Completed',
  'cancelled': 'Cancelled',
};

/// Membuka sheet Update Progress. true jika tersimpan.
Future<bool> bukaSheetProgres(BuildContext context,
    {required int id, required String nomor, required String judul}) async {
  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (_) => _ProgressSheet(id: id, nomor: nomor, judul: judul),
  );
  return ok == true;
}

class _ProgressSheet extends StatefulWidget {
  const _ProgressSheet(
      {required this.id, required this.nomor, required this.judul});
  final int id;
  final String nomor, judul;

  @override
  State<_ProgressSheet> createState() => _ProgressSheetState();
}

class _ProgressSheetState extends State<_ProgressSheet> {
  final _catatan = TextEditingController();
  String? _pilihan, _error;
  DateTime? _selesai, _sparepart;
  XFile? _foto;
  bool _adaFoto = false, _siap = false, _kirim = false;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    setState(() => _error = null);
    try {
      final d = await JobOrderService.instance.ambilDetail(widget.id);
      if (!mounted) return;
      setState(() {
        _pilihan = _status.containsKey(d.status) ? d.status : null;
        _adaFoto = d.completedPhotoUrl != null;
        _siap = true;
      });
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  String _iso(DateTime d) => d.toIso8601String().substring(0, 10);

  Future<void> _ambilFoto(ImageSource sumber) async {
    final foto = await ImagePicker()
        .pickImage(source: sumber, imageQuality: 80, maxWidth: 1920);
    if (foto != null && mounted) setState(() => _foto = foto);
  }

  Future<void> _simpan() async {
    final salah = _pilihan == null
        ? 'Pilih status.'
        : _pilihan == 'waiting_sparepart' && _sparepart == null
            ? 'Isi estimasi sparepart tersedia.'
            : _pilihan == 'completed' && _foto == null && !_adaFoto
                ? 'Foto penyelesaian wajib diisi.'
                : null;
    if (salah != null) return setState(() => _error = salah);
    setState(() {
      _kirim = true;
      _error = null;
    });
    try {
      final token = await ApiClient.instance
          .ambilCsrfToken(path: '/user/job-orders');
      final data = FormData.fromMap({
        'status': _pilihan,
        'completion_notes': _catatan.text.trim(),
        if (_selesai != null) 'actual_end_date': _iso(_selesai!),
        if (_pilihan == 'waiting_sparepart')
          'estimated_sparepart_date': _iso(_sparepart!),
        if (_pilihan == 'completed' && _foto != null)
          'completed_attachment': MultipartFile.fromBytes(
              await _foto!.readAsBytes(),
              filename: _foto!.name.contains('.')
                  ? _foto!.name
                  : 'selesai.jpg'),
      });
      final res = await ApiClient.instance.dio.post(
        '/user/job-orders/${widget.id}/update-progress',
        data: data,
        options: Options(headers: {'X-CSRF-TOKEN': token}),
      );
      if (res.data is! Map || res.data['success'] != true) throw Exception();
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      final body = e is DioException ? e.response?.data : null;
      if (!mounted) return;
      setState(() {
        _kirim = false;
        _error = body is Map ? '${body['message']}' : 'Gagal menyimpan.';
      });
    }
  }

  InputDecoration _hias([String? hint]) {
    OutlineInputBorder b(Color c) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: BorderSide(color: c));
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: _bg,
      enabledBorder: b(_line),
      focusedBorder: b(_navy),
    );
  }

  Widget _label(String teks) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Text(teks,
            style:
                const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
      );

  Widget _tanggal(DateTime? nilai, ValueChanged<DateTime> isi,
          {DateTime? awal}) =>
      InkWell(
        onTap: () async {
          final d = await showDatePicker(
            context: context,
            initialDate: nilai ?? DateTime.now(),
            firstDate: awal ?? DateTime(2020),
            lastDate: DateTime(2035),
          );
          if (d != null && mounted) setState(() => isi(d));
        },
        child: InputDecorator(
          decoration: _hias(),
          child: Text(nilai == null
              ? 'Pilih tanggal'
              : '${nilai.day}/${nilai.month}/${nilai.year}'),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 20),
          title: const Text('Update Progress',
              style: TextStyle(
                  color: _navy, fontSize: 20, fontWeight: FontWeight.w700)),
          subtitle: Text('${widget.nomor} · ${widget.judul}'),
          trailing: IconButton.outlined(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context)),
        ),
        const Divider(height: 1, color: _line),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: !_siap
                ? Padding(
                    padding: const EdgeInsets.all(32),
                    child: Center(
                      child: _error == null
                          ? const CircularProgressIndicator()
                          : TextButton(
                              onPressed: _muat,
                              child: const Text('Coba lagi')),
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _label('Status *'),
                      DropdownButtonFormField<String>(
                        initialValue: _pilihan,
                        isExpanded: true,
                        decoration: _hias('Pilih status'),
                        items: [
                          for (final e in _status.entries)
                            DropdownMenuItem(
                                value: e.key, child: Text(e.value)),
                        ],
                        onChanged: (v) => setState(() => _pilihan = v),
                      ),
                      if (_pilihan == 'waiting_sparepart') ...[
                        _label('Estimasi Sparepart Tersedia *'),
                        _tanggal(_sparepart, (d) => _sparepart = d,
                            awal: DateUtils.dateOnly(DateTime.now())),
                      ],
                      _label('Tanggal Selesai Aktual'),
                      _tanggal(_selesai, (d) => _selesai = d),
                      if (_pilihan == 'completed') ...[
                        _label(_adaFoto
                            ? 'Ganti Foto Penyelesaian (Opsional)'
                            : 'Foto Penyelesaian *'),
                        Row(children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _ambilFoto(ImageSource.camera),
                              icon: const Icon(Icons.camera_alt_outlined),
                              label: const Text('Kamera'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _ambilFoto(ImageSource.gallery),
                              icon: const Icon(Icons.image_outlined),
                              label: const Text('Galeri'),
                            ),
                          ),
                        ]),
                        if (_foto != null) Text('Dipilih: ${_foto!.name}'),
                      ],
                      _label('Catatan Penyelesaian (Opsional)'),
                      TextField(
                        controller: _catatan,
                        maxLines: 3,
                        decoration: _hias(
                            'Tambahkan catatan penyelesaian pekerjaan...'),
                      ),
                    ],
                  ),
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: Text(_error!, style: const TextStyle(color: Colors.red)),
          ),
        const Divider(height: 1, color: _line),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
          child: Row(children: [
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size(90, 48)),
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: _navy,
                    minimumSize: const Size.fromHeight(48)),
                icon: const Icon(Icons.save_outlined),
                label: Text(_kirim ? 'Menyimpan...' : 'Update Progress'),
                onPressed: _siap && !_kirim ? _simpan : null,
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}
