// Lokasi: lib/features/review/review_page.dart
import 'package:flutter/material.dart';

import '../../core/navigation/app_routes.dart';
import '../../shared/widgets/app_bottom_bar.dart';
import '../notif/notif_page.dart';
import '../profile/profile_page.dart';
import 'review_data.dart';
import '../../shared/widgets/pull_refresh.dart';

const _navy = Color(0xFF193A65);
const _blue = Color(0xFF0A93D1);
const _ink = Color(0xFF141413);
const _bg = Color(0xFFF3F0E8);
const _line = Color(0xFFDFDCD3);
const _soft = Color(0xFFDDF0FA);
const _amber = Color(0xFFF5A623);
const _green = Color(0xFF0F7A55);
const _star = Color(0xFFF5B301);

/// [canSeeIncoming] true untuk Teknik, Super Admin, dan Manager:
/// mereka mendapat tab "Review masuk" dan bisa melihat isi semua review.
/// Pembuat JO biasa hanya "Yang saya nilai"; review miliknya tampil
/// di kartu daftar Job Order.
class ReviewPage extends StatefulWidget {
  const ReviewPage({super.key, this.canSeeIncoming = false});

  final bool canSeeIncoming;

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  final _store = ReviewStore.instance;
  int? _tabPilihan; // null = belum dipilih user

  /// Tab "Review masuk" muncul jika server mengirim review dari orang lain.
  bool get _adaMasuk => widget.canSeeIncoming || _store.masuk.isNotEmpty;

  int get _tab {
    if (!_adaMasuk) return 0;
    return _tabPilihan ?? (_store.items.any((e) => e.milikSaya) ? 0 : 1);
  }
  String _query = '';
  String _fMine = 'semua'; // semua | belum | sudah
  String _fIn = 'semua'; // semua | baru | bintang5 | perlu

  @override
  void initState() {
    super.initState();
    _store.muatJoSaya();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE3F1FD),
      bottomNavigationBar: NotifBottomBar(
        current: AppTab.review,
        onHome: () => Navigator.popUntil(context, (r) => r.isFirst),
        onProfile: () => Navigator.push(context, tabRoute(const ProfilePage())),
      ),
      body: Column(children: [
        ListenableBuilder(
            listenable: _store, builder: (context, _) => _header()),
        Expanded(
          // Latar batik biru, sama seperti header dan kartu di daftar JO.
          child: Container(
            decoration: const BoxDecoration(
              color: Color(0xFFE3F1FD),
              image: DecorationImage(
                image: AssetImage('assets/images/header_bg.jpeg'),
                repeat: ImageRepeat.repeat,
              ),
            ),
            child: ListenableBuilder(
              listenable: _store,
              builder: (context, _) => PullRefresh(
                onRefresh: _store.muatJoSaya,
                child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                    children: [
                      if (_adaMasuk) ...[_toggle(), const SizedBox(height: 16)],
                      if (_tab == 0) ..._mine() else ..._incoming(),
                    ],
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  // ---------- Umum ----------

  /// Kotak biru di atas: tombol kembali putih bulat + judul.
  Widget _header() => Container(
        width: double.infinity,
        color: _blue,
        padding: EdgeInsets.fromLTRB(
            16, MediaQuery.paddingOf(context).top + 12, 16, 14),
        child: Row(children: [
          IconButton.filled(
            style: IconButton.styleFrom(
                backgroundColor: Colors.white, foregroundColor: _ink),
            icon: const Icon(Icons.chevron_left),
            onPressed: () => Navigator.maybePop(context),
          ),
          const SizedBox(width: 12),
          Text(
            _tab == 1 ? 'Review masuk' : 'Review',
            style: const TextStyle(color: _ink, fontSize: 17, fontWeight: FontWeight.w800),
          ),
        ]),
      );

  Widget _toggle() => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: _line),
        ),
        child: Row(children: [
          for (final (i, label) in ['Yang saya nilai', 'Review masuk'].indexed)
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() {
                  _tabPilihan = i;
                  _query = '';
                }),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: _tab == i ? _navy : Colors.transparent,
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: Text(label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: _tab == i ? Colors.white : const Color(0xFF5B6272),
                          fontWeight: FontWeight.w700,
                          fontSize: 13)),
                ),
              ),
            ),
        ]),
      );

  Widget _search(String hint) => TextField(
        onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: const Icon(Icons.search),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(28),
              borderSide: const BorderSide(color: _line)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(28),
              borderSide: const BorderSide(color: _blue)),
        ),
      );

  Widget _chips(List<(String, String, int)> data, String selected, ValueChanged<String> onPick) =>
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final (value, label, count) in data)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () => setState(() => onPick(value)),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: selected == value ? _navy : Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: selected == value ? _navy : _line),
                  ),
                  child: Text.rich(TextSpan(children: [
                    TextSpan(
                        text: label,
                        style: TextStyle(
                            color: selected == value ? Colors.white : _ink,
                            fontWeight: FontWeight.w700,
                            fontSize: 13)),
                    TextSpan(
                        text: '  $count',
                        style: TextStyle(
                            color: selected == value ? Colors.white70 : const Color(0xFF5B6272),
                            fontSize: 12)),
                  ])),
                ),
              ),
            ),
        ]),
      );

  Widget _stars(int? rating, {double size = 18}) => Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 1; i <= 5; i++)
          Icon(i <= (rating ?? 0) ? Icons.star_rounded : Icons.star_outline_rounded,
              size: size, color: i <= (rating ?? 0) ? _star : const Color(0xFFC9C6BD)),
      ]);

  Widget _avatar(String nama, {Color color = _soft, Color teks = _navy, double size = 34}) =>
      CircleAvatar(
        radius: size / 2,
        backgroundColor: color,
        child: Text(inisial(nama),
            style: TextStyle(color: teks, fontSize: size * 0.34, fontWeight: FontWeight.w800)),
      );

  Widget _badge(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
        child: Text(text,
            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
      );

  Widget _kosong(String teks) => Padding(
        padding: const EdgeInsets.all(40),
        child: Center(child: Text(teks, textAlign: TextAlign.center)),
      );

  Widget _kotak(List<Widget> anak) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _line),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(children: anak),
      );

  // ---------- Tab 1: Yang saya nilai ----------

  List<Widget> _mine() {
    final semua = _store.items.where((e) => e.milikSaya).toList();
    if (semua.isEmpty && _store.memuat) {
      return [
        const Padding(
          padding: EdgeInsets.all(40),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (semua.isEmpty && _store.galat != null) {
      return [
        _kosong('Gagal memuat job order.\n${_store.galat}'),
        Center(
          child: OutlinedButton(
            onPressed: _store.muatJoSaya,
            child: const Text('Coba lagi'),
          ),
        ),
      ];
    }
    final belum = semua.where((e) => !e.sudah).length;
    final sudah = semua.length - belum;
    final tampil = semua.where((e) {
      final cocok = switch (_fMine) {
        'belum' => !e.sudah,
        'sudah' => e.sudah,
        _ => true,
      };
      return cocok &&
          (e.nomor.toLowerCase().contains(_query) || e.judul.toLowerCase().contains(_query));
    }).toList();

    return [
      Row(children: [
        Expanded(child: _stat('Menunggu review', belum, dark: true)),
        const SizedBox(width: 12),
        Expanded(child: _stat('Sudah direview', sudah)),
      ]),
      const SizedBox(height: 16),
      _search('Cari nomor atau judul...'),
      const SizedBox(height: 12),
      _chips([
        ('semua', 'Semua', semua.length),
        ('belum', 'Belum', belum),
        ('sudah', 'Sudah', sudah),
      ], _fMine, (v) => _fMine = v),
      const SizedBox(height: 16),
      if (tampil.isEmpty)
        _kosong(semua.isEmpty
            ? 'Belum ada job order selesai yang bisa Anda nilai.'
            : 'Tidak ada job order yang cocok.')
      else
        _kotak([
          for (final (i, e) in tampil.indexed) ...[
            if (i > 0) const Divider(height: 1, color: _line),
            _mineCard(e),
          ],
        ]),
    ];
  }

  Widget _stat(String label, int angka, {bool dark = false}) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: dark ? _navy : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: dark ? null : Border.all(color: _line),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: TextStyle(color: dark ? Colors.white70 : const Color(0xFF5B6272), fontSize: 13)),
          const SizedBox(height: 14),
          Text('$angka',
              style: TextStyle(
                  color: dark ? Colors.white : _navy, fontSize: 32, fontWeight: FontWeight.w800)),
        ]),
      );

  Widget _mineCard(ReviewItem e) {
    // Pembuat JO biasa tidak melihat isi review di sini.
    const sembunyi = false; // server sudah menyaring hak lihat
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(e.nomor,
              style: const TextStyle(
                  color: Color(0xFF5B6272), fontSize: 12, fontWeight: FontWeight.w700)),
          _badge(e.sudah ? 'Sudah direview' : 'Belum direview', e.sudah ? _green : _amber),
        ]),
        const SizedBox(height: 10),
        Text(e.judul,
            style: const TextStyle(color: _navy, fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        Row(children: [
          _avatar(e.penerima),
          const SizedBox(width: 10),
          Expanded(
            child: Text('${e.penerima} · Jadwal ${tglPendek(e.selesai)}',
                style: const TextStyle(fontSize: 13, color: Color(0xFF5B6272))),
          ),
        ]),
        const SizedBox(height: 10),
        if (sembunyi)
          const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.check_circle, color: _green, size: 18),
            SizedBox(width: 8),
            Expanded(
              child: Text('Review Anda tersimpan dan tampil di daftar Job Order.',
                  style: TextStyle(fontSize: 13, color: Color(0xFF5B6272))),
            ),
          ])
        else ...[
          Row(children: [
            _stars(e.rating),
            const SizedBox(width: 8),
            Text(e.sudah ? e.rating!.toStringAsFixed(1) : 'Menunggu penilaian Anda',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: e.sudah ? FontWeight.w800 : FontWeight.w400,
                    color: e.sudah ? _ink : const Color(0xFF5B6272))),
          ]),
          if (e.sudah && e.pesan != null) ...[
            const SizedBox(height: 8),
            Text('"${e.pesan}"',
                style: const TextStyle(fontSize: 13, color: Color(0xFF3F4654))),
          ],
          const SizedBox(height: 14),
          e.sudah
              ? OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _ink,
                    side: const BorderSide(color: _line),
                    minimumSize: const Size.fromHeight(48),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: () => _lihatReview(e),
                  child: const Text('Lihat review', style: TextStyle(fontWeight: FontWeight.w700)),
                )
              : FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: _navy,
                    minimumSize: const Size.fromHeight(50),
                    padding: const EdgeInsets.only(left: 24, right: 6),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: () => tampilkanFormReview(context, e),
                  child: const Row(children: [
                    Expanded(child: Text('Beri review')),
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: _blue,
                      child: Icon(Icons.arrow_forward, color: Colors.white, size: 18),
                    ),
                  ]),
                ),
        ],
      ]),
    );
  }

  // ---------- Tab 2: Review masuk ----------

  List<Widget> _incoming() {
    final semua = _store.masuk
      ..sort((a, b) => b.tanggalReview!.compareTo(a.tanggalReview!));
    final tampil = semua.where((e) {
      final cocok = switch (_fIn) {
        'baru' => e.baru,
        'bintang5' => e.rating == 5,
        'perlu' => e.rating! <= 3,
        _ => true,
      };
      return cocok &&
          (e.nomor.toLowerCase().contains(_query) ||
              e.judul.toLowerCase().contains(_query) ||
              (e.pemberi ?? '').toLowerCase().contains(_query) ||
              e.penerima.toLowerCase().contains(_query));
    }).toList();

    return [
      _ringkasan(semua),
      const SizedBox(height: 16),
      _search('Cari nomor, judul, nama...'),
      const SizedBox(height: 12),
      _chips([
        ('semua', 'Semua', semua.length),
        ('baru', 'Baru', semua.where((e) => e.baru).length),
        ('bintang5', 'Bintang 5', semua.where((e) => e.rating == 5).length),
        ('perlu', 'Perlu perhatian', semua.where((e) => e.rating! <= 3).length),
      ], _fIn, (v) => _fIn = v),
      const SizedBox(height: 16),
      if (tampil.isEmpty)
        _kosong(semua.isEmpty
            ? 'Belum ada review.'
            : 'Belum ada review yang cocok.')
      else
        _kotak([
          for (final (i, e) in tampil.indexed) ...[
            if (i > 0) const Divider(height: 1, color: _line),
            _incomingCard(e),
          ],
        ]),
    ];
  }

  Widget _ringkasan(List<ReviewItem> semua) {
    final n = semua.length;
    final rata = n == 0 ? 0.0 : semua.fold<int>(0, (a, e) => a + e.rating!) / n;
    int persen(int bintang) =>
        n == 0 ? 0 : (semua.where((e) => e.rating == bintang).length * 100 / n).round();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _line),
      ),
      child: Column(children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(rata.toStringAsFixed(1),
              style: const TextStyle(color: _navy, fontSize: 44, fontWeight: FontWeight.w800)),
          const SizedBox(width: 6),
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text('dari 5', style: TextStyle(color: Color(0xFF5B6272))),
          ),
          const Spacer(),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            _stars(rata.round(), size: 16),
            const SizedBox(height: 4),
            Text('$n penilaian',
                style: const TextStyle(fontSize: 12, color: Color(0xFF5B6272))),
          ]),
        ]),
        const SizedBox(height: 12),
        for (var b = 5; b >= 1; b--)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              Text('$b', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
              const SizedBox(width: 4),
              const Icon(Icons.star_rounded, size: 14, color: _star),
              const SizedBox(width: 8),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: persen(b) / 100,
                    minHeight: 8,
                    backgroundColor: const Color(0xFFE9EEF3),
                    color: _navy,
                  ),
                ),
              ),
              SizedBox(
                width: 42,
                child: Text('${persen(b)}%',
                    textAlign: TextAlign.right, style: const TextStyle(fontSize: 12)),
              ),
            ]),
          ),
      ]),
    );
  }

  Widget _incomingCard(ReviewItem e) => InkWell(
        onTap: () => _lihatReview(e),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('${e.nomor} · ${waktuLalu(e.tanggalReview!)}',
                  style: const TextStyle(color: Color(0xFF5B6272), fontSize: 12)),
              if (e.baru)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(color: _blue, borderRadius: BorderRadius.circular(8)),
                  child: const Text('Baru',
                      style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
                ),
            ]),
            const SizedBox(height: 8),
            Text(e.judul,
                style: const TextStyle(color: _navy, fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Row(children: [
              _stars(e.rating),
              const SizedBox(width: 8),
              Text('${e.rating} dari 5',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
            ]),
            if (e.pesan != null) ...[
              const SizedBox(height: 10),
              Text('"${e.pesan}"', style: const TextStyle(fontSize: 14, height: 1.4)),
            ],
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: _orang('PEMBERI REVIEW', e.pemberi ?? '-', e.peranPemberi ?? '', false)),
              const SizedBox(width: 10),
              Expanded(child: _orang('PENERIMA REVIEW', e.penerima, e.peranPenerima, true)),
            ]),
          ]),
        ),
      );

  Widget _orang(String judul, String nama, String peran, bool sorot) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: sorot ? _soft : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: sorot ? _blue.withValues(alpha: .3) : _line),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(judul,
              style: const TextStyle(
                  fontSize: 9.5, fontWeight: FontWeight.w800, color: Color(0xFF5B6272))),
          const SizedBox(height: 8),
          Row(children: [
            _avatar(nama, color: _navy, teks: Colors.white, size: 30),
            const SizedBox(width: 8),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(nama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                Text(peran,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: Color(0xFF5B6272))),
              ]),
            ),
          ]),
        ]),
      );

  // ---------- Lihat review ----------

  Future<void> _lihatReview(ReviewItem e) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        builder: (_) => _LihatSheet(item: e, stars: _stars),
      );
}

/// Membuka form review; dipakai di halaman Review dan di daftar Job Order.
Future<void> tampilkanFormReview(BuildContext context, ReviewItem e) async {
  final hasil = await showModalBottomSheet<_FormHasil>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => _FormSheet(item: e),
  );
  if (hasil == null || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  String info;
  try {
    await ReviewStore.instance
        .kirim(e, rating: hasil.rating, tags: hasil.tags, pesan: hasil.pesan);
    info = 'Review terkirim.';
  } catch (err) {
    info = 'Gagal mengirim review. $err';
  }
  messenger.showSnackBar(SnackBar(content: Text(info)));
}

// ---------- Lihat review ----------

class _LihatSheet extends StatelessWidget {
  const _LihatSheet({required this.item, required this.stars});

  final ReviewItem item;
  final Widget Function(int?, {double size}) stars;

  @override
  Widget build(BuildContext context) {
    final e = item;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
                color: const Color(0xFF0A74B0), borderRadius: BorderRadius.circular(20)),
            child: Text(e.nomor,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          ),
          IconButton.filled(
            style: IconButton.styleFrom(backgroundColor: _bg, foregroundColor: _ink),
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
          ),
        ]),
        const SizedBox(height: 12),
        Text(e.judul,
            style: const TextStyle(color: _navy, fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Row(children: [
          stars(e.rating, size: 22),
          const SizedBox(width: 10),
          Text('${e.rating}.0', style: const TextStyle(fontWeight: FontWeight.w800)),
          const Spacer(),
          if (e.tanggalReview != null)
            Text(tglPanjang(e.tanggalReview!),
                style: const TextStyle(fontSize: 13, color: Color(0xFF5B6272))),
        ]),
        if (e.tags.isNotEmpty) ...[
          const SizedBox(height: 20),
          const Text('Yang sudah baik',
              style: TextStyle(color: _navy, fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final t in e.tags)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(color: _navy, borderRadius: BorderRadius.circular(20)),
                child: Text(t,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
              ),
          ]),
        ],
        if (e.pesan != null) ...[
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: _soft, borderRadius: BorderRadius.circular(16)),
            child: Text('"${e.pesan}"',
                style: const TextStyle(color: _navy, fontSize: 15, fontWeight: FontWeight.w600)),
          ),
        ],
        const SizedBox(height: 16),
        Text('Dinilai oleh ${e.pemberi ?? '-'}',
            style: const TextStyle(fontSize: 13, color: Color(0xFF5B6272))),
        const SizedBox(height: 16),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: _navy,
            minimumSize: const Size.fromHeight(54),
            shape: const StadiumBorder(),
          ),
          onPressed: () => Navigator.pop(context),
          child: const Text('Tutup'),
        ),
      ]),
    );
  }
}

// ---------- Form beri review ----------

class _FormHasil {
  _FormHasil(this.rating, this.tags, this.pesan);
  final int rating;
  final List<String> tags;
  final String pesan;
}

class _FormSheet extends StatefulWidget {
  const _FormSheet({required this.item});

  final ReviewItem item;

  @override
  State<_FormSheet> createState() => _FormSheetState();
}

class _FormSheetState extends State<_FormSheet> {
  int _rating = 0;
  final _tags = <String>{};
  final _pesan = TextEditingController();

  @override
  void dispose() {
    _pesan.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.item;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(e.nomor,
              style: const TextStyle(
                  color: Color(0xFF5B6272), fontSize: 12, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(e.judul,
              style: const TextStyle(color: _navy, fontSize: 20, fontWeight: FontWeight.w800)),
          Text('Dikerjakan ${e.penerima} · Jadwal ${tglPendek(e.selesai)}',
              style: const TextStyle(fontSize: 13, color: Color(0xFF5B6272))),
          const SizedBox(height: 20),
          Center(
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  iconSize: 40,
                  onPressed: () => setState(() => _rating = i),
                  icon: Icon(i <= _rating ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: i <= _rating ? _star : const Color(0xFFC9C6BD)),
                ),
            ]),
          ),
          const SizedBox(height: 12),
          const Text('Yang sudah baik',
              style: TextStyle(color: _navy, fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final t in ReviewStore.pilihanTag)
              FilterChip(
                label: Text(t),
                selected: _tags.contains(t),
                showCheckmark: false,
                selectedColor: _navy,
                labelStyle: TextStyle(
                    color: _tags.contains(t) ? Colors.white : _ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 12),
                shape: const StadiumBorder(side: BorderSide(color: _line)),
                onSelected: (v) => setState(() => v ? _tags.add(t) : _tags.remove(t)),
              ),
          ]),
          const SizedBox(height: 16),
          TextField(
            controller: _pesan,
            maxLines: 3,
            maxLength: 500,
            decoration: InputDecoration(
              hintText: 'Tulis pesan atau masukan (opsional)',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _navy,
              minimumSize: const Size.fromHeight(54),
              shape: const StadiumBorder(),
            ),
            onPressed: _rating == 0
                ? null
                : () => Navigator.pop(context, _FormHasil(_rating, _tags.toList(), _pesan.text)),
            child: const Text('Kirim review'),
          ),
        ]),
      ),
    );
  }
}