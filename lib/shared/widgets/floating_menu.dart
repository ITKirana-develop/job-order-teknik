// lib/shared/widgets/floating_menu.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/auth/auth_service.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/session/app_session.dart';
import '../../core/theme/app_colors.dart';
import '../../features/auth/login_page.dart';

/// Dipasang di MaterialApp supaya tombol bisa mengatur navigasi.
final appNavigatorKey = GlobalKey<NavigatorState>();

/// Memberi tahu tombol setiap kali halaman berganti.
class FloatingMenuObserver extends NavigatorObserver {
  final changes = ValueNotifier<int>(0);

  void _notify() {
    // Ditunda satu frame: observer bisa dipanggil saat widget sedang dibangun.
    WidgetsBinding.instance.addPostFrameCallback((_) => changes.value++);
  }

  @override
  void didPush(Route route, Route? previousRoute) => _notify();
  @override
  void didPop(Route route, Route? previousRoute) => _notify();
  @override
  void didRemove(Route route, Route? previousRoute) => _notify();
  @override
  void didReplace({Route? newRoute, Route? oldRoute}) => _notify();
}

final floatingMenuObserver = FloatingMenuObserver();

/// Tombol melayang di semua halaman setelah login (mulai dari Beranda).
class FloatingMenu extends StatefulWidget {
  const FloatingMenu({super.key, required this.child});
  final Widget child;

  @override
  State<FloatingMenu> createState() => _FloatingMenuState();
}

class _FloatingMenuState extends State<FloatingMenu> {
  static const double _size = 56;

  bool _right = false; // sisi tempel; awalnya di kiri bawah
  double _y = 0.94; // posisi vertikal, 0 = atas, 1 = bawah
  Offset? _drag; // posisi saat sedang digeser
  bool _panelOpen = false;

  NavigatorState get _nav => appNavigatorKey.currentState!;

  Future<void> _openPanel() async {
    if (_panelOpen) return;
    _panelOpen = true;
    // Dicek sebelum panel dibuka, karena panel juga dihitung sebagai halaman.
    final bisaKembali = _nav.canPop();

    final pilih = await showDialog<String>(
      context: _nav.overlay!.context,
      barrierColor: Colors.black26,
      builder: (ctx) {
        Widget item(String id, IconData icon, String label,
                {bool aktif = true, Color warna = AppColors.blue}) =>
            SizedBox(
              width: 94,
              child: Opacity(
                opacity: aktif ? 1 : 0.4,
                child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: aktif ? () => Navigator.pop(ctx, id) : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    _Bola(size: 60, warna: warna, icon: icon),
                    const SizedBox(height: 8),
                    Text(label,
                        style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                  ]),
                ),
              ),
              ),
            );

        return Dialog(
          backgroundColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 24),
            child: Wrap(
              alignment: WrapAlignment.center,
              runSpacing: 12,
              children: [
                item('kembali', Icons.arrow_back_rounded, 'Kembali',
                    aktif: bisaKembali),
                item('beranda', Icons.home_rounded, 'Beranda'),
                item('keluar', Icons.power_settings_new_rounded, 'Keluar',
                    warna: AppColors.error),
              ],
            ),
          ),
        );
      },
    );
    _panelOpen = false;

    switch (pilih) {
      case 'kembali':
        _nav.maybePop();
      case 'beranda':
        _nav.popUntil((route) => route.isFirst);
      case 'keluar':
        _keluar();
    }
  }

  Future<void> _keluar() async {
    final pilih = await showDialog<String>(
      context: _nav.overlay!.context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar?'),
        content: const Text(
            'Kembali ke halaman login, atau tutup aplikasi saja?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'tutup'),
            child: const Text('Tutup aplikasi'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'login'),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Ke Login'),
          ),
        ],
      ),
    );

    if (pilih == 'tutup') {
      await SystemNavigator.pop();
    } else if (pilih == 'login') {
      await AuthService.instance.logout();
      _nav.pushAndRemoveUntil(
          fadeRoute(const LoginPage()), (route) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: ValueListenableBuilder<int>(
            valueListenable: floatingMenuObserver.changes,
            // Disembunyikan di Splash dan Login.
            builder: (context, _, __) => AppSession.instance.isLoggedIn
                ? _button(context)
                : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }

  Widget _button(BuildContext context) {
    final media = MediaQuery.of(context);
    final padding = media.padding;
    // Tetap di atas bar bawah dan keyboard.
    final bawah = media.viewInsets.bottom > 0
        ? media.viewInsets.bottom + 12
        : padding.bottom + 84;
    return LayoutBuilder(builder: (context, c) {
      const minX = 12.0;
      final maxX = c.maxWidth - _size - 12;
      final minY = padding.top + 12;
      final range = (c.maxHeight - _size - bawah - minY)
          .clamp(0.0, double.infinity);

      final rest = Offset(_right ? maxX : minX, minY + range * _y);
      final pos = _drag ?? rest;

      return Stack(children: [
        Positioned(
          left: pos.dx,
          top: pos.dy,
          child: GestureDetector(
            onPanStart: (_) => setState(() => _drag = rest),
            onPanUpdate: (d) =>
                setState(() => _drag = (_drag ?? rest) + d.delta),
            onPanEnd: (_) => setState(() {
              final end = _drag ?? rest;
              _right = end.dx + _size / 2 > c.maxWidth / 2;
              if (range > 0) _y = ((end.dy - minY) / range).clamp(0.0, 1.0);
              _drag = null;
            }),
            onTap: _openPanel,
            child: const _Bola(
              size: _size,
              warna: AppColors.blue,
              icon: Icons.menu_rounded,
            ),
          ),
        ),
      ]);
    });
  }
}
/// Tombol bulat: warna lembut dengan bayangan supaya tampak timbul.
class _Bola extends StatelessWidget {
  const _Bola({required this.size, required this.warna, required this.icon});

  final double size;
  final Color warna;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Color.lerp(Colors.white, warna, 0.08)!],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33193A65),
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
          BoxShadow(
            color: Color(0x1F193A65),
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Icon(icon, color: warna, size: size * 0.44),
    );
  }
} 