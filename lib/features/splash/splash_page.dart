import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../home/home_page.dart';
import '../../core/navigation/app_routes.dart';
import '../auth/login_page.dart';
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with TickerProviderStateMixin {
  // Satu urutan animasi pembuka (±1,6 detik).
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  // Gelombang di belakang logo selama aplikasi menyiapkan data.
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  late final Animation<double> _circles = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.0, 0.55, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _logo = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.15, 0.65, curve: Curves.easeOutBack),
  );
  late final Animation<double> _title = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.45, 0.85, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _subtitle = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.6, 1.0, curve: Curves.easeOutCubic),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    // Hormati pengaturan "kurangi animasi" di HP.
    if (MediaQuery.of(context).disableAnimations) {
      _intro.value = 1;
    } else {
      await _intro.forward();
      if (!mounted) return;
      _pulse.repeat();
    }

    // TODO: ganti jeda ini dengan pengecekan nyata,
    // mis. baca token login & ambil data awal dari API K-WEED.
    await Future.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;

    Navigator.of(context).pushReplacement(fadeRoute(const LoginPage()));
  }

  @override
  void dispose() {
    _intro.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.navy,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: AppColors.navy,
        body: AnimatedBuilder(
          animation: Listenable.merge([_intro, _pulse]),
          builder: (context, _) {
            final c = _circles.value;
            return Stack(
              children: [
                // Lingkaran biru, masuk dari kanan atas.
                Positioned(
                  top: -64 - 120 * (1 - c),
                  right: -64 - 120 * (1 - c),
                  child: const _Circle(size: 192, color: AppColors.blue),
                ),
                // Lingkaran krem + titik navy, masuk dari kiri bawah.
                Positioned(
                  bottom: -96 - 160 * (1 - c),
                  left: -80 - 160 * (1 - c),
                  child: const _CreamCircle(),
                ),
                Center(child: _buildBrand()),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildBrand() {
    final logo = _logo.value;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 160,
          height: 160,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (_pulse.isAnimating) _PulseRing(progress: _pulse.value),
              Opacity(
                opacity: logo.clamp(0.0, 1.0),
                child: Transform.scale(
                  scale: 0.6 + 0.4 * logo,
                  child: const _LogoMark(),
                ),
              ),
            ],
          ),
        ),
        _RiseIn(
          progress: _title.value,
          child: const Text(
            'JOB ORDER',
            style: TextStyle(
              color: AppColors.white,
              fontSize: 32,
              fontWeight: FontWeight.w800,
              height: 36 / 32,
              letterSpacing: -0.8,
            ),
          ),
        ),
        const SizedBox(height: 4),
        _RiseIn(
          progress: _subtitle.value,
          child: const Text(
            'PT. Kirana Food International',
            style: TextStyle(
              color: AppColors.cream,
              fontSize: 15,
              fontWeight: FontWeight.w500,
              height: 22 / 15,
            ),
          ),
        ),
      ],
    );
  }
}

/// Kotak putih logo. Ganti isi [child] dengan logo asli:
/// Image.asset('assets/images/logo.png', width: 60)
class _LogoMark extends StatelessWidget {
  const _LogoMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x47141413),
            blurRadius: 32,
            spreadRadius: -10,
            offset: Offset(0, 16),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: const Icon(Icons.handyman_rounded, size: 48, color: AppColors.navy),
    );
  }
}

class _PulseRing extends StatelessWidget {
  const _PulseRing({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final t = Curves.easeOut.transform(progress);
    return Opacity(
      opacity: (1 - t) * 0.45,
      child: Container(
        width: 96 + 64 * t,
        height: 96 + 64 * t,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24 + 24 * t),
          border: Border.all(color: AppColors.white, width: 2),
        ),
      ),
    );
  }
}

class _RiseIn extends StatelessWidget {
  const _RiseIn({required this.progress, required this.child});

  final double progress;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: progress,
      child: Transform.translate(
        offset: Offset(0, 16 * (1 - progress)),
        child: child,
      ),
    );
  }
}

class _Circle extends StatelessWidget {
  const _Circle({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _CreamCircle extends StatelessWidget {
  const _CreamCircle();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 256,
      height: 256,
      child: Stack(
        children: [
          _Circle(size: 256, color: AppColors.cream),
          Positioned(
            top: 24,
            left: 112,
            child: _Circle(size: 40, color: AppColors.navy),
          ),
        ],
      ),
    );
  }
}
