import 'package:flutter/material.dart';
import '../job_order/create_job_order_page.dart';
import '../job_order/job_order_list_page.dart';
import '../job_order/job_order_detail_loader.dart';
import '../job_order/my_created_job_orders_page.dart';
import '../job_order/my_created_loader.dart';
import '../profile/profile_page.dart';
import '../notif/notif_page.dart';
import '../review/review_access.dart';
import '../review/review_page.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/session/app_session.dart';
import '../../core/session/user_model.dart';
import '../../shared/widgets/app_bottom_bar.dart';
import '../../shared/widgets/app_logo.dart';
import '../../shared/widgets/pull_refresh.dart';
import '../../core/auth/auth_service.dart';

class _C {
  static const signalBlue = Color(0xFF0A93D1);
  static const navy = Color(0xFF193A65);
  static const warmConcrete = Color(0xFFF3F0E8);
  static const ink = Color(0xFF141413);
  static const inkMuted = Color(0xFF5F5E58);
  static const outline = Color(0xFFC9C6BF);
  static const sky = Color(0xFF8CC8EC);
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Future<void> _segarkan() async {
    try {
      await AuthService.instance.muatUlangUser();
      if (mounted) setState(() {});
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal memuat ulang. Coba lagi.')));
    }
  }

  void _soon(BuildContext context, String feature) =>
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('$feature belum tersedia')));

  void _openProfile(BuildContext context) =>
      Navigator.of(context).push(tabRoute(const ProfilePage()));

  static const _createPath = '/user/job-orders/create';
  static const _listPath = '/user/job-orders';
  static const _minePath = '/user/job-orders/my-created';

  void _openCreate(BuildContext context) => Navigator.push(
        context,
        fadeRoute(const CreateJobOrderPage()),
      );

  void _openMenu(BuildContext context, HomeMenu menu) {
    if (menu.path.endsWith(_minePath)) {
      Navigator.push(
        context,
        fadeRoute(Builder(
          builder: (pageContext) => MyCreatedJobOrdersPage(
            userName: AppSession.instance.currentUser?.name ?? '',
            loader: muatJoSayaAsli,
            onCreate: () => _openCreate(pageContext),
            // Detail asli dari Laravel (sama seperti di daftar JO).
            onOpenDetail: (id) => Navigator.push(
              pageContext,
              fadeRoute(JobOrderDetailLoader(id: id)),
            ),
            onProfile: () => _openProfile(pageContext),
            bottomBar: NotifBottomBar(
              onHome: () => Navigator.popUntil(pageContext, (r) => r.isFirst),
              onReview: () => Navigator.push(
                pageContext,
                tabRoute(ReviewPage(canSeeIncoming: bisaLihatSemuaReview())),
              ),
              onProfile: () => _openProfile(pageContext),
            ),
            onNavTap: (i) {
              switch (i) {
                case 0:
                  Navigator.popUntil(pageContext, (r) => r.isFirst);
                case 1:
                  Navigator.push(
                    pageContext,
                    tabRoute(ReviewPage(canSeeIncoming: bisaLihatSemuaReview())),
                  );
                case 2:
                  bukaNotif(pageContext);
                case 3:
                  _openProfile(pageContext);
              }
            },
          ),
        )),
      );
    } else if (menu.path.endsWith(_listPath)) {
      Navigator.push(
        context,
        fadeRoute(const JobOrderListPage()),
      );
    } else {
      _soon(context, menu.title);
    }
  }

  IconData _icon(HomeMenu menu) {
    if (menu.path.endsWith(_minePath)) return Icons.check_box_outlined;
    if (menu.path.endsWith(_listPath)) return Icons.format_list_bulleted_rounded;
    return Icons.build_outlined;
  }

  @override
  Widget build(BuildContext context) {
    const headerH = 250.0;
    const overlap = 34.0;

    // Semua data user dibaca dari satu sumber.
    final user = AppSession.instance.currentUser;
    final userName = user?.firstName ?? '';
    final roleName = user?.roleName ?? 'K-WEED';
    final lastLogin = user?.lastLogin;

    final allMenus = user?.menus ?? const <HomeMenu>[];
    final canCreate = allMenus.any((m) => m.path.endsWith(_createPath));
    // Daftar dan Job Order Saya ditaruh paling depan.
    int urutan(HomeMenu m) => m.path.endsWith(_listPath)
        ? 0
        : m.path.endsWith(_minePath)
            ? 1
            : 2;
    // Hanya menu Job Order yang ditampilkan.
    final menus = allMenus
        .where((m) => m.path.endsWith(_listPath) || m.path.endsWith(_minePath))
        .toList()
      ..sort((a, b) => urutan(a).compareTo(urutan(b)));

    // Urutan kartu: Request (biru), lalu putih, lalu biru muda.
    final cards = <Widget>[
      if (canCreate) _RequestCard(onTap: () => _openCreate(context)),
      for (final (i, menu) in menus.indexed)
        _RequestCard(
          title: menu.title,
          subtitle: menu.desc,
          icon: _icon(menu),
          color: i.isEven ? Colors.white : const Color(0xFFCDEBFB),
          onTap: () => _openMenu(context, menu),
        ),
    ];

    return Scaffold(
      backgroundColor: _C.warmConcrete,
      extendBody: true, // foto menerus sampai ke belakang navigasi
      bottomNavigationBar: NotifBottomBar(
        current: AppTab.home,
        onReview: () => Navigator.of(context).push(
          tabRoute(ReviewPage(canSeeIncoming: bisaLihatSemuaReview())),
        ),
        onProfile: () => _openProfile(context),
      ),
      body: PullRefresh(
        onRefresh: _segarkan,
        child: CustomScrollView(
          slivers: [
            // Satu layar penuh: hanya bisa di-scroll kalau layarnya terlalu pendek.
            SliverFillRemaining(
              hasScrollBody: false,
              child: Column(
                children: [
                  // Header dan semua kartu kecuali yang paling bawah.
                  Stack(
                    children: [
                      _Header(height: headerH, userName: userName, roleName: roleName, initials: user?.initials ?? '', onProfile: () => _openProfile(context)),
                      Padding(
                        padding: const EdgeInsets.only(top: headerH - overlap),
                        child: Column(
                          children: [
                            for (final card in cards.take(cards.isEmpty ? 0 : cards.length - 1)) ...[
                              card,
                              const SizedBox(height: 14),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  // Foto di bawah, hanya ditimpa oleh kartu terakhir.
                  Expanded(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 260),
                      child: Stack(
                        children: [
                          Positioned(
                            top: 60,
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: _PlantPhoto(lastLogin: lastLogin),
                          ),
                          if (cards.isNotEmpty) cards.last,
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.height, required this.userName, required this.roleName, required this.initials, required this.onProfile});
  final double height;
  final String userName, roleName, initials;
  final VoidCallback onProfile;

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
                const AppLogo(size: 44, radius: 14, iconSize: 24),
                const SizedBox(width: 10),
                const Text('JOB ORDER',
                    style: TextStyle(
                        color: Color.fromRGBO(25, 58, 101, 1),
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3)),
                const Spacer(),
                Material(
                  color: Colors.white,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onProfile,
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Center(
                        child: Text(initials,
                            style: const TextStyle(
                                color: _C.navy,
                                fontSize: 15,
                                fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ),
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
            Text(roleName,
                style: const TextStyle(
                    color: _C.navy,
                    fontSize: 14,
                    fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({
    required this.onTap,
    this.title = 'Request Job Order',
    this.subtitle = 'Buat job order baru untuk perbaikan atau perawatan mesin',
    this.icon = Icons.add_rounded,
    this.color = _C.signalBlue,
  });
  final VoidCallback onTap;
  final String title, subtitle;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 56, right: 20),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: color,
            borderRadius: BorderRadius.circular(28),
            elevation: 6,
            shadowColor: color.withOpacity(0.4),
            child: InkWell(
              borderRadius: BorderRadius.circular(28),
              onTap: onTap,
              child: Container(
                constraints: const BoxConstraints(minHeight: 138),
                padding: const EdgeInsets.fromLTRB(56, 16, 16, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title,
                              style: const TextStyle(
                                  color: _C.ink,
                                  fontSize: 19,
                                  height: 1.15,
                                  fontWeight: FontWeight.w700)),
                          const SizedBox(height: 6),
                          Text(subtitle,
                              style: const TextStyle(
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
                child: Icon(icon, size: 34, color: _C.signalBlue),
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
  final String? lastLogin;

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
            top: 98, // di bawah kartu yang menimpa foto
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                decoration: BoxDecoration(
                  color: _C.warmConcrete,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                    lastLogin == null
                        ? 'Selamat datang'
                        : 'Login terakhir $lastLogin',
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