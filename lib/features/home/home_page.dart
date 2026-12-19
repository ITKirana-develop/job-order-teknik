import 'package:flutter/material.dart';
import '../job_order/create_job_order_page.dart';
import '../job_order/job_order_list_page.dart';
import '../job_order/my_created_job_orders_page.dart';

class _C {
  static const signalBlue = Color(0xFF0A93D1);
  static const navy = Color(0xFF193A65);
  static const warmConcrete = Color(0xFFF3F0E8);
  static const ink = Color(0xFF141413);
  static const inkMuted = Color(0xFF5F5E58);
  static const outline = Color(0xFFC9C6BF);
  static const sky = Color(0xFF8CC8EC);
}

class HomePage extends StatelessWidget {
  const HomePage({super.key, this.userName = 'Super', this.lastLogin = '03 Des 2026, 08:29'});

  final String userName;
  final String lastLogin;

  @override
  Widget build(BuildContext context) {
    const headerH = 250.0;
    const cardH = 146.0;
    const overlap = 34.0;

    return Scaffold(
      backgroundColor: _C.warmConcrete,
      extendBody: true, // foto menerus sampai ke belakang navigasi
      bottomNavigationBar: const _BottomBar(),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: SizedBox(
              height: headerH + cardH - overlap,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  _Header(height: headerH, userName: userName),
                  Positioned(
                    top: headerH - overlap,
                    left: 20,
                    right: 20,
                    child: SizedBox(
                      height: cardH,
                      child: Row(
                        children: [
                          Expanded(
                            child: _MenuCard(
                              title: 'Daftar Pesanan Pekerjaan',
                              subtitle: 'Semua job order',
                              icon: Icons.format_list_bulleted_rounded,
                              dark: false,
                              onTap: () { Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const JobOrderListPage()),
                              );},
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: _MenuCard(
                              title: 'Job Order Saya',
                              subtitle: 'Yang saya buat',
                              icon: Icons.check_box_outlined,
                              dark: true,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (pageContext) => MyCreatedJobOrdersPage(
                                      onCreate: () => Navigator.push(
                                        pageContext,
                                        MaterialPageRoute(builder: (_) => const CreateJobOrderPage()),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 20)),
          SliverToBoxAdapter(child: _RequestCard(onTap: () {Navigator.push(
  context,
  MaterialPageRoute(builder: (_) => const CreateJobOrderPage()),
);})),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
          SliverFillRemaining(
            hasScrollBody: false,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 260),
              child: _PlantPhoto(lastLogin: lastLogin),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.height, required this.userName});
  final double height;
  final String userName;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return ClipRRect(
      borderRadius: const BorderRadius.only(bottomRight: Radius.circular(72)),
      child: Container(
        height: height,
        width: double.infinity,
        decoration: const BoxDecoration(
          color: _C.sky, // cadangan kalau gambar gagal dimuat
          image: DecorationImage(
            image: AssetImage('assets/images/header_bg.jpeg'),
            repeat: ImageRepeat.repeat, // motif diulang, tidak ditarik
          ),
        ),
        padding: EdgeInsets.fromLTRB(20, top + 12, 20, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                const SizedBox(width: 10),
                const Text('JOB ORDER',
                    style: TextStyle(
                        color: Color.fromRGBO(25, 58, 101, 1),
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3)),
                const Spacer(),
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.person_outline_rounded,
                      color: _C.navy, size: 22),
                ),
              ],
            ),
            const SizedBox(height: 40),
            Text('Halo, $userName',
                style: const TextStyle(
                    color: _C.navy,
                    fontSize: 32,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8)),
            const SizedBox(height: 6),
            const Text('Divisi Teknik',
                style: TextStyle(
                    color: _C.navy,
                    fontSize: 14,
                    fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.dark,
    required this.onTap,
  });
  final String title, subtitle;
  final IconData icon;
  final bool dark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: dark ? _C.navy : Colors.white,
      borderRadius: BorderRadius.circular(26),
      elevation: 6,
      shadowColor: Colors.black26,
      child: InkWell(
        borderRadius: BorderRadius.circular(26),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: dark ? _C.signalBlue : _C.warmConcrete,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 22, color: dark ? Colors.white : _C.navy),
              ),
              const Spacer(),
              Text(title,
                  style: TextStyle(
                      color: dark ? Colors.white : _C.ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(subtitle,
                  style: TextStyle(
                      color: dark ? const Color(0xFFE5E2DA) : _C.inkMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 56, right: 20),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: _C.signalBlue,
            borderRadius: BorderRadius.circular(28),
            elevation: 6,
            shadowColor: _C.signalBlue.withOpacity(0.4),
            child: InkWell(
              borderRadius: BorderRadius.circular(28),
              onTap: onTap,
              child: Container(
                constraints: const BoxConstraints(minHeight: 138),
                padding: const EdgeInsets.fromLTRB(56, 16, 16, 16),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Permintaan\nPesanan Pekerjaan',
                              style: TextStyle(
                                  color: _C.ink,
                                  fontSize: 19,
                                  height: 1.15,
                                  fontWeight: FontWeight.w700)),
                          SizedBox(height: 6),
                          Text('Buat job order baru untuk perbaikan atau perawatan mesin',
                              style: TextStyle(
                                  color: _C.ink,
                                  fontSize: 11.5,
                                  height: 1.35,
                                  fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 52,
                      height: 82,
                      decoration: BoxDecoration(
                        color: _C.warmConcrete,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: const Icon(Icons.north_east_rounded, size: 20, color: _C.ink),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: -44,
            top: 0,
            bottom: 0,
            child: Center(
              child: Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: _C.navy,
                  shape: BoxShape.circle,
                  border: Border.all(color: _C.warmConcrete, width: 5),
                ),
                child: const Icon(Icons.add_rounded, size: 34, color: _C.signalBlue),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlantPhoto extends StatelessWidget {
  const _PlantPhoto({required this.lastLogin});
  final String lastLogin;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(48)),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/plant.jpg',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(color: _C.navy),
          ),
          Container(color: const Color.fromARGB(136, 34, 100, 187).withOpacity(0.35)),
          Positioned(
            top: 24,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                decoration: BoxDecoration(
                  color: _C.warmConcrete,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text('Login terakhir $lastLogin',
                    style: const TextStyle(
                        color: _C.ink, fontSize: 11.5, fontWeight: FontWeight.w600)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar();

  void _soon(BuildContext context, String feature) =>
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('$feature belum tersedia')));

  @override
  Widget build(BuildContext context) {
    Widget item(IconData icon, String label, VoidCallback onTap) => Expanded(
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, color: Colors.white, size: 20),
                Text(label,
                    style: const TextStyle(color: Colors.white, fontSize: 11)),
              ]),
            ),
          ),
        );
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: Material(
          color: _C.navy,
          borderRadius: BorderRadius.circular(30),
          clipBehavior: Clip.antiAlias,
          child: Row(children: [
            // Sudah di Beranda, jadi tidak ada aksi
            item(Icons.home_rounded, 'Beranda', () {}),
            item(Icons.star_outline, 'Review', () => _soon(context, 'Review')),
            item(Icons.notifications_outlined, 'Notif',
                () => _soon(context, 'Notifikasi')),
            item(Icons.person_outline, 'Profil', () => _soon(context, 'Profil')),
          ]),
        ),
      ),
    );
  }
}