// lib/features/job_order/create_job_order_page.dart
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'job_order_service.dart';
import 'picker_sheet.dart';

const _navy = Color(0xFF193A65);
const _blue = Color(0xFF0A93D1);
const _ink = Color(0xFF141413);
const _bg = Color(0xFFF3F0E8);
const _line = Color(0xFFDFDCD3);
const _card = Color(0xFFE3F1FD);
const _red = Color(0xFFD64545);

class CreateJobOrderPage extends StatefulWidget {
  const CreateJobOrderPage({super.key});

  @override
  State<CreateJobOrderPage> createState() => _CreateJobOrderPageState();
}

class _CreateJobOrderPageState extends State<CreateJobOrderPage> {
  final _title = TextEditingController();
  final _desc = TextEditingController();
  String? _location, _subArea, _classification, _division, _category;
  int _priority = 2;
  bool _maintenance = false;
  bool _sending = false;
  bool _memuat = true; // pilihan form sedang diambil
  Uint8List? _photo;
  String? _photoName;

  static const _locations = {
    'Workshop': 'Workshop', 'Kantor': 'Kantor', 'Produksi': 'Produksi', 'NBB': 'NBB',
    'Hanggar': 'Hanggar', 'Pos': 'Pos', 'Gardu': 'Gardu', 'Outdoor': 'Outdoor',
  };
  // Sama dengan JobOrder::getClassificationOptions() di web
  static const _classifications = {
    'electricity': 'Electricity', 'forklift': 'Forklift',
    'IQF-ABF-CPF-ICE FLAKE': 'IQF-ABF-CPF-ICE FLAKE',
    'Mayekawa-CSR-CHILL-AC': 'Mayekawa-CSR-CHILL-AC',
    'Produksi': 'Produksi', 'Sipil': 'Sipil', 'Workshop': 'Workshop', 'WTP-WWTP': 'WTP-WWTP',
  };
  // Dibaca dari form web (ID = ID di database).
  Map<String, String> _divisions = {};
  Map<String, String> _divisionCodes = {};
  Map<String, String> _subAreas = {};
  static const _categories = {
    'corrective': 'Corrective (kerusakan ringan)',
    'breakdown': 'Breakdown (mesin berhenti)',
    'improvement': 'Improvement (usulan)',
  };

  @override
  void initState() {
    super.initState();
    _muatOpsi();
  }

  Future<void> _muatOpsi() async {
    try {
      final opsi = await JobOrderService.instance.ambilOpsiForm();
      if (!mounted) return;
      setState(() {
        _divisions = {for (final e in opsi.divisi.entries) e.key: e.value.nama};
        _divisionCodes = {for (final e in opsi.divisi.entries) e.key: e.value.kode};
        _subAreas = {for (final e in opsi.subArea.entries) e.key: e.value.nama};
      });
    } catch (e) {
      if (!mounted) return;
      _popup('Gagal memuat pilihan', '$e', isError: true);
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    final validType = RegExp(r'\.(jpe?g|png|gif)$', caseSensitive: false).hasMatch(file.name);
    if (!validType) {
      _popup('Format tidak didukung', 'Gunakan foto JPG, PNG, atau GIF.', isError: true);
    } else if (bytes.length > 10 * 1024 * 1024) {
      _popup('Foto terlalu besar', 'Ukuran maksimal 10MB.', isError: true);
    } else {
      setState(() {
        _photo = bytes;
        _photoName = file.name;
      });
    }
  }

  List<String> _validate() => [
        if (_title.text.trim().length < 5) 'Judul minimal 5 karakter',
        if (_desc.text.trim().length < 10) 'Deskripsi minimal 10 karakter',
        if (_location == null) 'Pilih lokasi utama',
        if (_location == 'Produksi' && _subArea == null) 'Pilih line produksi',
        if (_classification == null) 'Pilih klasifikasi',
        if (_maintenance && _category == null) 'Pilih kategori kerusakan',
      ];

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final errors = _validate();
    if (errors.isNotEmpty) {
      _popup('Data belum lengkap', errors.map((e) => '• $e').join('\n'), isError: true);
      return;
    }
    setState(() => _sending = true);
    try {
      final nomor = await JobOrderService.instance.buatBaru(
        judul: _title.text.trim(),
        deskripsi: _desc.text.trim(),
        lokasi: _location!,
        klasifikasi: _classification!,
        prioritas: _priority,
        subArea: _location == 'Produksi' ? _subArea : null,
        divisi: _division,
        kategoriMaintenance: _maintenance ? _category : null,
        foto: _photo,
        namaFoto: _photoName,
      );
      if (!mounted) return;
      setState(() => _sending = false);
      await _popup('Berhasil', 'Job order $nomor berhasil dibuat.');
      if (mounted) Navigator.maybePop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      _popup('Gagal mengirim', '$e'.replaceFirst('Exception: ', ''), isError: true);
    }
  }

  Future<void> _confirmReset() async {
    final yes = await _popup('Reset form?', 'Semua isian dan foto akan dihapus.',
        confirmText: 'Ya, reset', showCancel: true);
    if (yes != true || !mounted) return;
    setState(() {
      _title.clear();
      _desc.clear();
      _location = _subArea = _classification = _division = _category = null;
      _priority = 2;
      _maintenance = false;
      _photo = null;
      _photoName = null;
    });
  }

  // Popup sementara, akan disesuaikan dengan desain popup
  Future<bool?> _popup(String title, String message,
      {bool isError = false, bool showCancel = false, String confirmText = 'OK'}) {
    final color = isError ? _red : _blue;
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        icon: Icon(isError ? Icons.error_outline : Icons.info_outline, color: color, size: 44),
        title: Text(title, textAlign: TextAlign.center),
        content: Text(message, textAlign: TextAlign.center),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          if (showCancel)
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _navy),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirmText),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _blue,
        surfaceTintColor: _blue,
        toolbarHeight: 84,
        leading: Center(
          child: IconButton.filled(
            style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: _ink),
            icon: const Icon(Icons.chevron_left),
            onPressed: () => Navigator.maybePop(context),
          ),
        ),
        leadingWidth: 68,
        titleSpacing: 0,
        title: const FittedBox(
          child: Text('Permintaan Pesanan Pekerjaan',
              style: TextStyle(color: _ink, fontSize: 18, fontWeight: FontWeight.w700)),
        ),
      ),
      body: Stack(
        children: [
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                _section(1, 'Detail pekerjaan', [
                  _field('Judul pekerjaan', _title, 'Contoh: Perbaikan AC Lantai 3'),
                  _field('Deskripsi', _desc, 'Jelaskan detail pekerjaan atau kendala...', lines: 3),
                ]),
                _section(2, 'Lokasi & kategori', [
                  _picker('Lokasi utama', 'Pilih lokasi utama', 'Pilih area lokasi pekerjaan',
                      _location, _locations,
                      (v) => setState(() {
                            _location = v;
                            _subArea = null;
                          })),
                  if (_location == 'Produksi')
                    _picker('Line produksi', 'Pilih line produksi', 'Pilih line tempat pekerjaan',
                        _subArea, _subAreas, (v) => setState(() => _subArea = v)),
                  _picker('Klasifikasi', 'Pilih klasifikasi', 'Pilih kategori teknis pekerjaan',
                      _classification, _classifications,
                      (v) => setState(() => _classification = v),
                      searchHint: 'Cari klasifikasi...'),
                  _picker('Divisi (opsional)', 'Pilih divisi (opsional)',
                      'Pilih divisi terkait jika ada', _division, _divisions,
                      (v) => setState(() => _division = v),
                      searchHint: 'Cari divisi atau kode...',
                      codes: _divisionCodes,
                      clearable: true),
                ]),
                _section(3, 'Prioritas', [
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final (i, label) in ['Rendah', 'Sedang', 'Tinggi', 'Mendesak'].indexed)
                      ChoiceChip(
                        label: Text(label),
                        selected: _priority == i + 1,
                        showCheckmark: false,
                        shape: const StadiumBorder(),
                        side: const BorderSide(color: _line),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        backgroundColor: Colors.white,
                        selectedColor: _blue,
                        labelStyle: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: _priority == i + 1 ? Colors.white : _ink),
                        onSelected: (_) => setState(() => _priority = i + 1),
                      ),
                  ]),
                  const Divider(height: 24, color: _line),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Laporan kerusakan / perawatan mesin?',
                        style: TextStyle(fontSize: 13)),
                    value: _maintenance,
                    activeTrackColor: _blue,
                    onChanged: (v) => setState(() {
                      _maintenance = v;
                      if (!v) _category = null;
                    }),
                  ),
                  if (_maintenance)
                    _picker('Kategori', 'Pilih kategori', 'Usulan awal, dikonfirmasi Teknik',
                        _category, _categories, (v) => setState(() => _category = v)),
                ]),
                _section(4, 'Foto awal (Before)', [_photoBox()], trailing: 'Opsional'),
                const SizedBox(height: 8),
                Row(children: [
                  OutlinedButton.icon(
                    onPressed: _sending ? null : _confirmReset,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reset'),
                    style: _touchStyle().copyWith(
                      minimumSize: const WidgetStatePropertyAll(Size(100, 58)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _sending ? null : _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: _navy,
                        overlayColor: _blue,
                        minimumSize: const Size.fromHeight(60),
                        padding: const EdgeInsets.fromLTRB(24, 0, 10, 0),
                      ),
                      child: Row(children: [
                        Expanded(child: Text(_sending ? 'Mengirim...' : 'Kirim Request')),
                        const CircleAvatar(
                          backgroundColor: Colors.white,
                          child: Icon(Icons.arrow_forward, color: _navy),
                        ),
                      ]),
                    ),
                  ),
                ]),
              ],
            ),
          ),
          // Putaran loading; layar tidak bisa diketuk selama menunggu.
          if (_memuat || _sending)
            const Positioned.fill(
              child: ColoredBox(
                color: Color(0x33000000),
                child: Center(child: CircularProgressIndicator(color: _blue)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _section(int number, String title, List<Widget> children, {String? trailing}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _card,
        image: const DecorationImage(
          image: AssetImage('assets/images/header_bg.jpeg'),
          repeat: ImageRepeat.repeat,
        ),
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: _navy,
            child: Text('$number', style: const TextStyle(color: Colors.white, fontSize: 12)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(title,
                style: const TextStyle(color: _navy, fontSize: 16, fontWeight: FontWeight.w700)),
          ),
          if (trailing != null) Text(trailing, style: const TextStyle(fontSize: 13)),
        ]),
        const SizedBox(height: 12),
        ...children,
      ]),
    );
  }

  Widget _labeled(String label, Widget child) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 6),
            child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          ),
          child,
        ]),
      );

  Widget _field(String label, TextEditingController c, String hint, {int lines = 1}) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(24),
      borderSide: const BorderSide(color: _line),
    );
    return _labeled(
      label,
      TextField(
        controller: c,
        minLines: lines,
        maxLines: lines == 1 ? 1 : 6,
        decoration: InputDecoration(
          hintText: hint,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          enabledBorder: border,
          focusedBorder: border.copyWith(borderSide: const BorderSide(color: _blue, width: 2)),
        ),
      ),
    );
  }

  // Biru saat ditekan, disorot kursor, atau sudah terisi
  ButtonStyle _touchStyle({bool active = false}) {
    bool touched(Set<WidgetState> s) =>
        s.contains(WidgetState.pressed) ||
        s.contains(WidgetState.hovered) ||
        s.contains(WidgetState.focused);
    return ButtonStyle(
      foregroundColor: const WidgetStatePropertyAll(_ink),
      backgroundColor: WidgetStateProperty.resolveWith(
          (s) => active || touched(s) ? const Color(0xFFDDF0FA) : Colors.white),
      side: WidgetStateProperty.resolveWith((s) => BorderSide(
          color: active || touched(s) ? _blue : _line,
          width: s.contains(WidgetState.pressed) ? 2 : 1)),
    );
  }

  Widget _picker(String label, String hint, String subtitle, String? value,
      Map<String, String> options, ValueChanged<String?> onChanged,
      {String? searchHint, Map<String, String>? codes, bool clearable = false}) {
    return _labeled(
      label,
      OutlinedButton(
        style: _touchStyle(active: value != null).copyWith(
          minimumSize: const WidgetStatePropertyAll(Size.fromHeight(50)),
          padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 20)),
        ),
        onPressed: () async {
          FocusScope.of(context).unfocus();
          final result = await showPickerSheet(context,
              title: label, subtitle: subtitle, options: options, selected: value,
              searchHint: searchHint, codes: codes, clearable: clearable);
          if (result == null || !mounted) return;
          onChanged(result.isEmpty ? null : result);
        },
        child: Row(children: [
          Expanded(child: Text(options[value] ?? hint, overflow: TextOverflow.ellipsis)),
          const Icon(Icons.keyboard_arrow_down),
        ]),
      ),
    );
  }

  Widget _photoBox() {
    if (_photo != null) {
      return Column(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Image.memory(_photo!, height: 180, width: double.infinity, fit: BoxFit.cover),
        ),
        TextButton.icon(
          onPressed: () => setState(() => _photo = null),
          icon: const Icon(Icons.close, color: _red),
          label: const Text('Hapus foto', style: TextStyle(color: _red)),
        ),
      ]);
    }
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: _line, width: 2),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: _pickPhoto,
        child: const Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Column(children: [
            Icon(Icons.photo_camera_outlined, color: _navy, size: 32),
            SizedBox(height: 8),
            Text('Ketuk untuk unggah foto', style: TextStyle(fontWeight: FontWeight.w700)),
            SizedBox(height: 4),
            Text('JPG, PNG, GIF (maks. 10MB)', style: TextStyle(fontSize: 12)),
          ]),
        ),
      ),
    );
  }
}