// lib/features/job_order/picker_sheet.dart
import 'package:flutter/material.dart';

const _navy = Color(0xFF193A65);
const _blue = Color(0xFF0A93D1);
const _ink = Color(0xFF141413);
const _bg = Color(0xFFF3F0E8);
const _line = Color(0xFFDFDCD3);

/// Hasil: nilai yang dipilih, '' jika dikosongkan, null jika ditutup.
Future<String?> showPickerSheet(
  BuildContext context, {
  required String title,
  required String subtitle,
  required Map<String, String> options,
  String? selected,
  String? searchHint,
  Map<String, String>? codes,
  bool clearable = false,
}) {
  var query = '';
  var picked = selected;
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) {
        final q = query.toLowerCase();
        final items = options.entries
            .where((e) => '${e.value} ${codes?[e.key] ?? ''}'.toLowerCase().contains(q))
            .toList();
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.75),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 16, 12),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(title,
                          style: const TextStyle(
                              color: _ink, fontSize: 18, fontWeight: FontWeight.w700)),
                      Text(subtitle, style: const TextStyle(fontSize: 12)),
                    ]),
                  ),
                  IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: _bg, foregroundColor: _ink),
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ]),
              ),
              if (searchHint != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: TextField(
                    onChanged: (v) => setSheet(() => query = v),
                    decoration: InputDecoration(
                      hintText: searchHint,
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: _bg,
                      isDense: true,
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
                ),
              if (clearable)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 12, 0),
                  child: Row(children: [
                    const Expanded(child: Text('Daftar divisi', style: TextStyle(fontSize: 12))),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, ''),
                      child: const Text('Kosongkan pilihan',
                          style: TextStyle(color: _blue, fontWeight: FontWeight.w700)),
                    ),
                  ]),
                ),
              const Divider(height: 1, color: _line),
              Flexible(
                child: items.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(32),
                        child: Text('Tidak ditemukan. Coba kata lain.'),
                      )
                    : ListView(
                        shrinkWrap: true,
                        padding: const EdgeInsets.all(12),
                        children: [
                          for (final e in items)
                            _tile(e.value, codes?[e.key], e.key == picked, () async {
                              setSheet(() => picked = e.key);
                              // jeda singkat agar warna biru terlihat
                              await Future.delayed(const Duration(milliseconds: 180));
                              if (ctx.mounted && ModalRoute.of(ctx)!.isCurrent) {
                                Navigator.pop(ctx, e.key);
                              }
                            }),
                        ],
                      ),
              ),
            ]),
          ),
        );
      },
    ),
  );
}

Widget _tile(String label, String? code, bool active, VoidCallback onTap) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Material(
      color: active ? const Color(0xFFDDF0FA) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: active ? _blue : Colors.transparent),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        splashColor: _blue.withValues(alpha: 0.2),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(children: [
            Expanded(
              child: Text(label,
                  style: TextStyle(fontWeight: active ? FontWeight.w700 : FontWeight.w400)),
            ),
            if (code != null)
              Container(
                margin: const EdgeInsets.only(right: 10),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: active ? Colors.white : _bg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(code,
                    style: const TextStyle(
                        color: _navy, fontSize: 10, fontWeight: FontWeight.w700)),
              ),
            Icon(active ? Icons.check_circle : Icons.circle_outlined,
                color: active ? _blue : _line),
          ]),
        ),
      ),
    ),
  );
}