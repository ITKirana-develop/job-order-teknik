// Lokasi: lib/features/notif/notif_page.dart
import 'package:flutter/material.dart';

import '../../core/navigation/app_routes.dart';
import '../../shared/widgets/app_bottom_bar.dart';
import '../job_order/job_order_detail_loader.dart';
import '../profile/profile_page.dart';
import '../review/review_access.dart';
import '../review/review_data.dart';
import '../review/review_page.dart';
import 'notif_store.dart';
import '../../shared/widgets/pull_refresh.dart';

const _navy = Color(0xFF193A65);
const _blue = Color(0xFF0A93D1);
const _ink = Color(0xFF141413);
const _line = Color(0xFFDFDCD3);
const _abu = Color(0xFF5B6272);
const _amber = Color(0xFFF5A623);

void bukaNotif(BuildContext context) =>
    Navigator.push(context, tabRoute(const NotifPage()));

/// Jarak tambahan navigator dari bawah, berlaku di semua halaman.
/// Makin besar angkanya, makin naik.
const double jarakNavigator = 20;

/// Menu bawah yang titik Notif-nya mengikuti jumlah tugas yang menunggu.
class NotifBottomBar extends StatelessWidget {
  const NotifBottomBar({
    super.key,
    this.current,
    this.onHome,
    this.onReview,
    this.onProfile,
  });

  final AppTab? current;
  final VoidCallback? onHome, onReview, onProfile;

  @override
  Widget build(BuildContext context) {
    // Memuat hanya jika data sudah lebih dari 2 menit.
    WidgetsBinding.instance
        .addPostFrameCallback((_) => NotifStore.instance.muatJikaPerlu());
    // SafeArea menghindari tombol/gesture HP, Padding menaikkan navigator.
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.only(bottom: jarakNavigator),
        child: ListenableBuilder(
          listenable: NotifStore.instance,
          builder: (context, _) => AppBottomBar(
            current: current,
            onHome: onHome,
            onReview: onReview,
            onNotif: () => bukaNotif(context),
            onProfile: onProfile,
            hasUnreadNotif: NotifStore.instance.jumlah > 0,
          ),
        ),
      ),
    );
  }
}

class NotifPage extends StatefulWidget {
  const NotifPage({super.key});

  @override
  State<NotifPage> createState() => _NotifPageState();
}

class _NotifPageState extends State<NotifPage> {
  final _store = NotifStore.instance;

  @override
  void initState() {
    super.initState();
    _store.muat();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE3F1FD),
      bottomNavigationBar: NotifBottomBar(
        current: AppTab.notif,
        onHome: () => Navigator.popUntil(context, (r) => r.isFirst),
        onReview: () => Navigator.push(
          context,
          tabRoute(ReviewPage(canSeeIncoming: bisaLihatSemuaReview())),
        ),
        onProfile: () => Navigator.push(context, tabRoute(const ProfilePage())),
      ),
      body: Column(children: [
        _header(),
        Expanded(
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
                onRefresh: _store.muat,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                  children: _isi(),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }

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
          const Text('Notifikasi',
              style: TextStyle(color: _ink, fontSize: 17, fontWeight: FontWeight.w800)),
        ]),
      );

  List<Widget> _isi() {
    final approval = _store.approval;
    final review = _store.menungguReview;

    if (_store.jumlah == 0) {
      if (_store.memuat) {
        return const [
          Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          ),
        ];
      }
      return [
        _pesan(_store.galat != null
            ? 'Gagal memuat notifikasi.\n${_store.galat}'
            : 'Tidak ada yang perlu dikerjakan sekarang.'),
        if (_store.galat != null)
          Center(
            child: OutlinedButton(
              onPressed: _store.muat,
              child: const Text('Coba lagi'),
            ),
          ),
      ];
    }

    return [
      if (approval.isNotEmpty) ...[
        _judulBagian('Perlu persetujuan Anda', approval.length),
        for (final t in approval)
          _kartu(
            ikon: Icons.fact_check_outlined,
            warna: _blue,
            nomor: t.nomor,
            waktu: t.dibuat,
            judul: t.judul,
            sub: '${t.pembuat}${t.peran.isEmpty ? '' : ' · ${t.peran}'}\n'
                '${t.level == 2 ? 'Persetujuan akhir (Staff)' : 'Persetujuan SPV'}',
            onTap: () => Navigator.push(
              context,
              fadeRoute(JobOrderDetailLoader(id: t.id)),
            ).then((_) => _store.muat()),
          ),
      ],
      if (review.isNotEmpty) ...[
        _judulBagian('Menunggu review Anda', review.length),
        for (final e in review)
          _kartu(
            ikon: Icons.star_rounded,
            warna: _amber,
            nomor: e.nomor,
            judul: e.judul,
            sub: 'Pekerjaan selesai. Beri penilaian untuk ${e.penerima}.',
            onTap: () => tampilkanFormReview(context, e),
          ),
      ],
    ];
  }

  Widget _pesan(String teks) => Padding(
        padding: const EdgeInsets.all(40),
        child: Center(child: Text(teks, textAlign: TextAlign.center)),
      );

  Widget _judulBagian(String teks, int jumlah) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
        child: Row(children: [
          Text(teks,
              style: const TextStyle(color: _navy, fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
            decoration: BoxDecoration(color: _navy, borderRadius: BorderRadius.circular(12)),
            child: Text('$jumlah',
                style: const TextStyle(
                    color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
          ),
        ]),
      );

  Widget _kartu({
    required IconData ikon,
    required Color warna,
    required String nomor,
    required String judul,
    required String sub,
    required VoidCallback onTap,
    DateTime? waktu,
  }) =>
      Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: warna.withValues(alpha: .15),
                child: Icon(ikon, color: warna),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(waktu == null ? nomor : '$nomor · ${waktuLalu(waktu)}',
                      style: const TextStyle(fontSize: 12, color: _abu)),
                  const SizedBox(height: 2),
                  Text(judul,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: _navy, fontSize: 15, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(sub, style: const TextStyle(fontSize: 12.5, color: _abu)),
                ]),
              ),
              const Icon(Icons.chevron_right, color: _abu),
            ]),
          ),
        ),
      );
}