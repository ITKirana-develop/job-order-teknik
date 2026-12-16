// lib/features/job_order/filter_sheets.dart
import 'package:flutter/material.dart';

const _navy = Color(0xFF193A65);
const _blue = Color(0xFF0A93D1);
const _ink = Color(0xFF141413);
const _bg = Color(0xFFF3F0E8);
const _line = Color(0xFFDFDCD3);
const _active = Color(0xFFDDF0FA);

enum FilterKind { status, priority, classification, approval, perPage }

class _Opt {
  const _Opt(this.value, this.label, {this.color, this.desc, this.outlined = false, this.dark = false});
  final String value, label;
  final String? desc;
  final Color? color;
  final bool outlined, dark; // dark = teks gelap di atas warna terang
}

// Nilai (value) sama dengan yang dipakai web
const _status = [
  _Opt('', 'Semua status'),
  _Opt('pending', 'Pending', color: Color(0xFF0A93D1)),
  _Opt('in_progress', 'Proses', color: Color(0xFF2F5BEA)),
  _Opt('waiting_sparepart', 'Tunggu sparepart', color: Color(0xFFB7791F)),
  _Opt('completed', 'Selesai', color: Color(0xFF0F7A55)),
  _Opt('cancelled', 'Dibatalkan', color: Color(0xFF6B7280)),
  _Opt('draft', 'Draft', color: Color(0xFF8A8A84)),
];
const _priority = [
  _Opt('1', 'Rendah', color: Color(0xFF6B7280), desc: 'Penanganan terjadwal'),
  _Opt('2', 'Sedang', color: Colors.white, outlined: true, desc: 'Prioritas standar'),
  _Opt('3', 'Tinggi', color: Color(0xFFF5A623), dark: true, desc: 'Perlu segera dicek'),
  _Opt('4', 'Mendesak', color: Color(0xFFC62828), desc: 'Tangani secepatnya'),
];
const _classification = [
  _Opt('', 'Semua klasifikasi'),
  _Opt('electricity', 'Electricity'),
  _Opt('forklift', 'Forklift'),
  _Opt('IQF-ABF-CPF-ICE FLAKE', 'IQF-ABF-CPF-ICE FLAKE'),
  _Opt('Mayekawa-CSR-CHILL-AC', 'Mayekawa-CSR-CHILL-AC'),
  _Opt('Produksi', 'Produksi'),
  _Opt('Sipil', 'Sipil'),
  _Opt('Workshop', 'Workshop'),
  _Opt('WTP-WWTP', 'WTP-WWTP'),
];
const _approval = [
  _Opt('', 'Semua persetujuan'),
  _Opt('approved', 'Approved', color: Color(0xFF0F7A55), desc: 'Disetujui penuh'),
  _Opt('pending_approval', 'SPV OK', color: _navy, desc: 'Disetujui supervisor'),
];

/// Hasil: nilai terpilih ('' = semua), atau null jika ditutup.
Future<String?> showFilterSheet(BuildContext context, FilterKind kind,
    {required String selected, required int total}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => _FilterSheet(kind: kind, selected: selected, total: total),
  );
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.kind, required this.selected, required this.total});
  final FilterKind kind;
  final String selected;
  final int total;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late String _sel = widget.kind == FilterKind.perPage && widget.selected.isEmpty
      ? '10'
      : widget.selected;
  String _query = '';

  (String, String) get _titles => switch (widget.kind) {
        FilterKind.status => ('Pilih status', 'Status pengerjaan job order'),
        FilterKind.priority => ('Pilih prioritas', 'Tingkat urgensi pekerjaan'),
        FilterKind.classification => ('Pilih klasifikasi', 'Jenis pekerjaan atau sistem terkait'),
        FilterKind.approval => ('Pilih persetujuan', 'Status persetujuan job order'),
        FilterKind.perPage => ('Jumlah per halaman', 'Banyaknya job order yang tampil'),
      };

  String get _default => widget.kind == FilterKind.perPage ? '10' : '';

  @override
  Widget build(BuildContext context) {
    final (title, subtitle) = _titles;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 16, 12),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title,
                      style: const TextStyle(
                          color: _navy, fontSize: 18, fontWeight: FontWeight.w700)),
                  Text(subtitle, style: const TextStyle(fontSize: 12)),
                ]),
              ),
              IconButton.filled(
                style: IconButton.styleFrom(backgroundColor: _bg, foregroundColor: _ink),
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ]),
          ),
          const Divider(height: 1, color: _line),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: _body(),
            ),
          ),
          const Divider(height: 1, color: _line),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: _ink,
                  side: const BorderSide(color: _line),
                  minimumSize: const Size(90, 52),
                ),
                onPressed: () => setState(() => _sel = _default),
                child: const Text('Reset'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: _navy,
                    overlayColor: _blue,
                    minimumSize: const Size.fromHeight(52),
                    padding: const EdgeInsets.only(left: 24, right: 8),
                  ),
                  onPressed: () => Navigator.pop(context, _sel),
                  child: const Row(children: [
                    Expanded(child: Text('Terapkan', textAlign: TextAlign.center)),
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: _blue,
                      child: Icon(Icons.check, color: Colors.white, size: 18),
                    ),
                  ]),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _body() => switch (widget.kind) {
        FilterKind.status => _list(_status),
        FilterKind.approval => _list(_approval),
        FilterKind.classification => Column(children: [
            TextField(
              onChanged: (v) => setState(() => _query = v.toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Cari klasifikasi',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: const BorderSide(color: _line)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: const BorderSide(color: _blue)),
              ),
            ),
            const SizedBox(height: 12),
            _list(_classification.where((o) => o.label.toLowerCase().contains(_query)).toList()),
          ]),
        FilterKind.priority => _priorityGrid(),
        FilterKind.perPage => _perPage(),
      };

  Widget _tileBox(bool on, Widget child, VoidCallback onTap, {Color? border}) => Material(
        color: on ? _active : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: on ? _blue : (border ?? _line), width: on ? 1.5 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(padding: const EdgeInsets.all(14), child: child),
        ),
      );

  Widget _check(bool on) => Icon(on ? Icons.check_circle : Icons.circle_outlined,
      color: on ? _blue : _line, size: 22);

  Widget _pill(_Opt o) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: o.color,
          borderRadius: BorderRadius.circular(20),
          border: o.outlined ? Border.all(color: _ink) : null,
        ),
        child: Text(o.label,
            style: TextStyle(
                color: o.outlined || o.dark ? _ink : Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700)),
      );

  Widget _list(List<_Opt> opts) => Column(children: [
        for (final o in opts)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _tileBox(
              _sel == o.value,
              Row(children: [
                Expanded(
                  child: o.color == null
                      ? Text(o.label,
                          style: TextStyle(
                              fontWeight: _sel == o.value ? FontWeight.w700 : FontWeight.w400))
                      : Row(children: [
                          _pill(o),
                          if (o.desc != null) ...[
                            const SizedBox(width: 10),
                            Flexible(child: Text(o.desc!, style: const TextStyle(fontSize: 12))),
                          ],
                        ]),
                ),
                _check(_sel == o.value),
              ]),
              () => setState(() => _sel = o.value),
            ),
          ),
      ]);

  Widget _priorityGrid() => Column(children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: SizedBox(
            width: double.infinity,
            child: _tileBox(
              _sel == '',
              Row(children: [
                Expanded(
                    child: Text('Semua prioritas',
                        style: TextStyle(
                            fontWeight: _sel == '' ? FontWeight.w700 : FontWeight.w400))),
                _check(_sel == ''),
              ]),
              () => setState(() => _sel = ''),
            ),
          ),
        ),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 1.55,
          children: [
            for (final o in _priority)
              _tileBox(
                _sel == o.value,
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    _pill(o),
                    _check(_sel == o.value),
                  ]),
                  const Spacer(),
                  Text(o.desc!, style: const TextStyle(fontSize: 12)),
                ]),
                () => setState(() => _sel = o.value),
              ),
          ],
        ),
      ]);

  Widget _perPage() {
    final n = int.parse(_sel);
    return Column(children: [
      Row(children: [
        for (final v in ['10', '25', '50'])
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: v == '50' ? 0 : 8),
              child: Material(
                color: _sel == v ? _navy : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: _sel == v ? _navy : _line),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => setState(() => _sel = v),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    child: Column(children: [
                      Text(v,
                          style: TextStyle(
                              color: _sel == v ? Colors.white : _navy,
                              fontSize: 24,
                              fontWeight: FontWeight.w800)),
                      Text('per halaman',
                          style: TextStyle(
                              color: _sel == v ? Colors.white : _ink, fontSize: 11)),
                    ]),
                  ),
                ),
              ),
            ),
          ),
      ]),
      const SizedBox(height: 12),
      Text('Menampilkan 1–${n < widget.total ? n : widget.total} dari ${widget.total} job order',
          style: const TextStyle(fontSize: 12)),
    ]);
  }
}
