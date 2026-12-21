// lib/features/job_order/assign_sheets.dart
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:html/parser.dart' as html_parser;

import '../../core/network/api_client.dart';
import '../../shared/widgets/primary_button.dart';
import 'job_order_service.dart';

const _navy = Color(0xFF193A65);
const _blue = Color(0xFF0A93D1);
const _ink = Color(0xFF141413);
const _bg = Color(0xFFF3F0E8);
const _line = Color(0xFFDFDCD3);
const _tint = Color(0xFFDDF0FA);

typedef _User = ({int id, String nama});

/// Cek PJ dan teknisi sebelum Update Progress.
Future<void> mulaiProgres(
  BuildContext context,
  JobOrderRingkas jo, {
  required VoidCallback onBerubah,
  required VoidCallback onLanjut,
}) async {
  try {
    final res = await ApiClient.instance.dio.get<String>(
      '/user/job-orders',
      queryParameters: {'search': jo.nomor, 'per_page': 50},
      options: Options(
          responseType: ResponseType.plain, headers: {'Accept': 'text/html'}),
    );
    final doc = html_parser.parse(res.data ?? '');
    String kelas(String k) => '#jobOrdersTable .$k[data-job-order-id="${jo.id}"]';
    final progres = doc.querySelector(kelas('update-progress-btn'));
    if (progres == null) throw Exception('Tombol progres tidak ditemukan');
    if (!context.mounted) return;

    bool? teknisi;
    if (jo.persetujuan == 'approved' &&
        progres.attributes['data-source-type'] != 'maintenance') {
      if (progres.attributes['data-has-pj'] == 'false') {
        teknisi = false;
      } else if (jo.teknisi == '-') {
        teknisi = true;
      }
    }
    if (teknisi == null) return onLanjut();

    final boleh = doc.querySelector(
            kelas(teknisi ? 'assign-tech-btn' : 'assign-pj-btn')) !=
        null;
    final tetapkan = await _popUp(context, teknisi: teknisi, boleh: boleh);
    if (tetapkan != true || !context.mounted) return;

    final tersimpan = await bukaSheetTetapkan(context,
        id: jo.id, nomor: jo.nomor, judul: jo.judul, teknisi: teknisi);
    if (tersimpan) onBerubah();
  } catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Gagal memeriksa Job Order. Coba lagi.')));
  }
}

/// Membuka sheet Tetapkan PJ / Teknisi. true jika tersimpan.
Future<bool> bukaSheetTetapkan(
  BuildContext context, {
  required int id,
  required String nomor,
  required String judul,
  required bool teknisi,
}) async {
  final tersimpan = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (_) =>
        _AssignSheet(id: id, nomor: nomor, judul: judul, teknisi: teknisi),
  );
  return tersimpan == true;
}

Future<bool?> _popUp(BuildContext context,
    {required bool teknisi, required bool boleh}) {
  final nama = teknisi ? 'Teknisi' : 'PJ';
  return showDialog<bool>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.all(20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const CircleAvatar(
            radius: 32,
            backgroundColor: _blue,
            child: Icon(Icons.warning_amber_rounded,
                color: Colors.white, size: 30),
          ),
          const SizedBox(height: 16),
          Text('$nama belum ditentukan',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: _ink, fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(
            'Progress belum bisa diperbarui. Tetapkan minimal satu '
            '${teknisi ? 'Teknisi' : 'PJ Teknik'} terlebih dahulu.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13),
          ),
          const SizedBox(height: 16),
          if (boleh)
            PrimaryButton(
                label: 'Tetapkan $nama',
                onPressed: () => Navigator.pop(ctx, true)),
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Nanti saja')),
        ]),
      ),
    ),
  );
}

class _AssignSheet extends StatefulWidget {
  const _AssignSheet(
      {required this.id,
      required this.nomor,
      required this.judul,
      required this.teknisi});
  final int id;
  final String nomor, judul;
  final bool teknisi;

  @override
  State<_AssignSheet> createState() => _AssignSheetState();
}

class _AssignSheetState extends State<_AssignSheet> {
  final _pilih = <int>[];
  List<_User>? _users;
  String _cari = '';
  String? _error;
  bool _kirim = false;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() => _error = null);
    try {
      final res = await ApiClient.instance.dio.get(
        widget.teknisi ? '/api/users/technicians' : '/api/users/pj-technics',
        options: Options(headers: {'Accept': 'application/json'}),
      );
      final list = res.data[widget.teknisi ? 'users' : 'pj_users'] as List;
      if (!mounted) return;
      setState(() => _users = [
            for (final u in list)
              (id: u['id'] as int, nama: '${u['full_name']}')
          ]);
    } catch (_) {
      if (mounted) setState(() => _error = 'Daftar gagal dimuat.');
    }
  }

  Future<void> _simpan() async {
    setState(() {
      _kirim = true;
      _error = null;
    });
    try {
      final token = await ApiClient.instance
          .ambilCsrfToken(path: '/user/job-orders');
      final aksi = widget.teknisi ? 'assign-technicians' : 'assign-pj';
      final res = await ApiClient.instance.dio.post(
        '/api/job-orders/${widget.id}/$aksi',
        data: {widget.teknisi ? 'technician_ids' : 'pj_ids': _pilih},
        options: Options(headers: {
          'Accept': 'application/json',
          'X-CSRF-TOKEN': token,
        }),
      );
      if (res.data is! Map || res.data['success'] != true) {
        throw Exception();
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      final data = e is DioException ? e.response?.data : null;
      if (!mounted) return;
      setState(() {
        _kirim = false;
        _error = data is Map ? '${data['message']}' : 'Gagal menyimpan.';
      });
    }
  }

  void _toggle(int id) => setState(
      () => _pilih.contains(id) ? _pilih.remove(id) : _pilih.add(id));

  @override
  Widget build(BuildContext context) {
    final nama = widget.teknisi ? 'Teknisi' : 'PJ';
    final users = _users ?? <_User>[];
    final dipilih = [
      for (final id in _pilih) users.firstWhere((u) => u.id == id)
    ];
    final lain = users.where((u) =>
        !_pilih.contains(u.id) &&
        u.nama.toLowerCase().contains(_cari.toLowerCase()));

    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.8,
        child: Column(children: [
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20),
            title: Text(
                widget.teknisi ? 'Tetapkan Teknisi' : 'Tetapkan PJ Teknik',
                style: const TextStyle(
                    color: _ink, fontSize: 20, fontWeight: FontWeight.w700)),
            subtitle: Text(
                widget.teknisi
                    ? 'Pilih satu atau lebih teknisi pelaksana untuk job order ini.'
                    : 'Bisa pilih lebih dari satu. Yang pertama dipilih jadi PJ utama.',
                style: const TextStyle(fontSize: 12)),
            trailing: IconButton.filled(
              style: IconButton.styleFrom(
                  backgroundColor: _bg, foregroundColor: _ink),
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: _bg, borderRadius: BorderRadius.circular(18)),
                  child: Text('Job order\n${widget.nomor} · ${widget.judul}',
                      style: const TextStyle(fontSize: 13)),
                ),
                const SizedBox(height: 12),
                if (widget.teknisi && dipilih.isNotEmpty)
                  Wrap(spacing: 8, children: [
                    for (final u in dipilih)
                      InputChip(
                        label: Text(u.nama,
                            style: const TextStyle(color: Colors.white)),
                        backgroundColor: _blue,
                        deleteIconColor: Colors.white,
                        shape: const StadiumBorder(),
                        onDeleted: () => _toggle(u.id),
                      ),
                  ]),
                TextField(
                  onChanged: (v) => setState(() => _cari = v),
                  decoration: InputDecoration(
                    hintText: 'Cari teknisi',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: _bg,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: const BorderSide(color: _line),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: const BorderSide(color: _blue),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (!widget.teknisi && dipilih.isNotEmpty)
                  Text('Terpilih (${dipilih.length})',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                if (_users == null && _error == null)
                  const Center(child: CircularProgressIndicator()),
                if (_users == null && _error != null)
                  TextButton(onPressed: _muat, child: const Text('Coba lagi')),
                for (final u in [...dipilih, ...lain]) _baris(u),
              ],
            ),
          ),
          if (_error != null)
            Text(_error!, style: const TextStyle(color: Colors.red)),
          const Divider(height: 1, color: _line),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
            child: Row(children: [
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size(90, 52), foregroundColor: _ink),
                onPressed: () => Navigator.pop(context),
                child: const Text('Batal'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                      backgroundColor: _navy,
                      minimumSize: const Size.fromHeight(52)),
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.check),
                  label: Text(_kirim
                      ? 'Menyimpan...'
                      : 'Tetapkan ${_pilih.isEmpty ? '' : '${_pilih.length} '}$nama'),
                  onPressed: _pilih.isEmpty || _kirim ? null : _simpan,
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _baris(_User u) {
    final aktif = _pilih.contains(u.id);
    final kata = u.nama.trim().split(RegExp(r'\s+'));
    final inisial = (kata.length > 1
            ? '${kata[0][0]}${kata[1][0]}'
            : u.nama.trim().padRight(2).substring(0, 2))
        .toUpperCase();
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: ListTile(
        onTap: () => _toggle(u.id),
        selected: aktif,
        selectedTileColor: _tint,
        selectedColor: _ink,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        leading: CircleAvatar(
          backgroundColor: aktif ? _navy : _bg,
          foregroundColor: aktif ? Colors.white : _ink,
          child: Text(inisial, style: const TextStyle(fontSize: 11)),
        ),
        title: Text(u.nama, style: const TextStyle(fontSize: 14)),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          if (!widget.teknisi && _pilih.isNotEmpty && _pilih.first == u.id)
            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: Chip(
                label: Text('★ PJ utama',
                    style: TextStyle(color: _blue, fontSize: 10)),
                backgroundColor: _ink,
                shape: StadiumBorder(),
              ),
            ),
          Icon(aktif ? Icons.check_circle : Icons.circle_outlined,
              color: aktif ? _blue : _line),
        ]),
      ),
    );
  }
}