import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/auth/auth_service.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/widgets/app_bottom_bar.dart';
import '../auth/login_page.dart';

// Token dari desain HTML yang belum ada di AppColors (soft-amber).
// Boleh dipindah ke app_colors.dart.
const _softAmber = Color(0xFFFEF0C7);
const _softAmberInk = Color(0xFF7A4F01);

class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    // TODO: ganti dengan data user dari AuthService / API.
    this.name = 'Super Administrator',
    this.role = 'PJ Departemen Sarpras',
    this.username = 'superadmin',
    this.email = 'sarpras@k-weed.id',
    this.phone = '0812-3456-7890',
    this.department = 'Sarpras',
    this.jobOrderCount = 6,
    this.doneCount = 4,
    this.rating = 4.9,
  });

  final String name, role, username, email, phone, department;
  final int jobOrderCount, doneCount;
  final double rating;

  static const double _avatar = 96;

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty);
    return parts.take(2).map((e) => e[0].toUpperCase()).join();
  }

  void _soon(BuildContext context, String feature) =>
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('$feature belum tersedia')));

  Future<void> _logout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar?'),
        content: const Text('Anda harus masuk lagi untuk memakai aplikasi.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;

    // TODO: sesuaikan nama method dengan AuthService kamu.
    await AuthService.instance.logout();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      fadeRoute(const LoginPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: AppColors.warmConcrete,
        bottomNavigationBar: AppBottomBar(
          current: AppTab.profile,
          onHome: () => Navigator.of(context).maybePop(),
          onReview: () => _soon(context, 'Review'),
          onNotif: () => _soon(context, 'Notifikasi'),
        ),
        body: SingleChildScrollView(
          child: Column(
            children: [
              // ── Kartu atas: foto + avatar + statistik ──────────────
              DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x14141413), // rgba(20,20,19,.08)
                      blurRadius: 24,
                      spreadRadius: -8,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    _Header(
                      top: top,
                      name: name,
                      role: role,
                      onBack: () => Navigator.of(context).maybePop(),
                      onBell: () => _soon(context, 'Notifikasi'),
                    ),
                    // Avatar menimpa header 48px (-mt-12).
                    Align(
                      alignment: Alignment.bottomCenter,
                      heightFactor: 0.5,
                      child: _Avatar(initials: _initials, size: _avatar),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                      child: IntrinsicHeight(
                        child: Row(
                          children: [
                            _Stat(value: '$jobOrderCount', label: 'Job Order'),
                            _Stat(
                              value: '$doneCount',
                              label: 'Selesai',
                              bordered: true,
                            ),
                            _Stat(value: rating.toStringAsFixed(1), label: 'Rating'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Daftar informasi akun ──────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x0F141413), // rgba(20,20,19,.06)
                        blurRadius: 18,
                        spreadRadius: -6,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Material(
                    color: AppColors.white,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                      side: const BorderSide(color: AppColors.outline),
                    ),
                    child: Column(
                      children: [
                        _InfoRow(
                          icon: Icons.person_outline_rounded,
                          bg: AppColors.softBlue,
                          fg: AppColors.softBlueInk,
                          label: 'Username',
                          value: username,
                        ),
                        const _Line(),
                        _InfoRow(
                          icon: Icons.mail_outline_rounded,
                          bg: AppColors.softCyan,
                          fg: AppColors.softCyanInk,
                          label: 'Email',
                          value: email,
                        ),
                        const _Line(),
                        _InfoRow(
                          icon: Icons.phone_outlined,
                          bg: _softAmber,
                          fg: _softAmberInk,
                          label: 'No. HP',
                          value: phone,
                          tabular: true,
                        ),
                        const _Line(),
                        _InfoRow(
                          icon: Icons.apartment_rounded,
                          bg: AppColors.softGray,
                          fg: AppColors.softGrayInk,
                          label: 'Departemen',
                          value: department,
                        ),
                        const _Line(),
                        _InfoRow(
                          icon: Icons.logout_rounded,
                          bg: AppColors.softRed,
                          fg: AppColors.softRedInk,
                          value: 'Keluar',
                          danger: true,
                          onTap: () => _logout(context),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.top,
    required this.name,
    required this.role,
    required this.onBack,
    required this.onBell,
  });

  final double top;
  final String name, role;
  final VoidCallback onBack, onBell;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      child: Stack(
        children: [
          // Foto + overlay navy 80%
          Positioned.fill(
            child: Image.asset(
              'assets/images/login_bg.jpg',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const ColoredBox(color: AppColors.navy),
            ),
          ),
          const Positioned.fill(child: ColoredBox(color: Color(0xCC193A65))),
          Padding(
            padding: EdgeInsets.fromLTRB(20, top + 20, 20, 64),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    _RoundButton(
                      icon: Icons.chevron_left_rounded,
                      iconSize: 26,
                      bg: AppColors.white,
                      fg: AppColors.ink,
                      onTap: onBack,
                      tooltip: 'Kembali ke beranda',
                    ),
                    const Spacer(),
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        _RoundButton(
                          icon: Icons.notifications_none_rounded,
                          iconSize: 20,
                          bg: const Color(0x26FFFFFF), // surface/15
                          fg: AppColors.white,
                          borderColor: const Color(0x40FFFFFF), // inverse/25
                          onTap: onBell,
                          tooltip: 'Notifikasi',
                        ),
                        Positioned(
                          top: 6,
                          right: 6,
                          child: IgnorePointer(
                            child: Container(
                              width: 14,
                              height: 14,
                              decoration: BoxDecoration(
                                color: AppColors.blue,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.navy, width: 2),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 20,
                    height: 24 / 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$role • K-WEED',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.surfaceContainer,
                    fontSize: 13,
                    height: 18 / 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.iconSize,
    required this.bg,
    required this.fg,
    required this.onTap,
    required this.tooltip,
    this.borderColor,
  });

  final IconData icon;
  final double iconSize;
  final Color bg, fg;
  final Color? borderColor;
  final VoidCallback onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: bg,
        shape: CircleBorder(
          side: borderColor == null
              ? BorderSide.none
              : BorderSide(color: borderColor!),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, size: iconSize, color: fg),
          ),
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.initials, required this.size});
  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.blue,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.white, width: 4),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 6,
            spreadRadius: -1,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Text(
        initials,
        style: const TextStyle(
          color: AppColors.ink,
          fontSize: 26,
          height: 30 / 26,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.6,
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, this.bordered = false});
  final String value, label;
  final bool bordered;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        decoration: bordered
            ? const BoxDecoration(
                border: Border.symmetric(
                  vertical: BorderSide(color: AppColors.outline),
                ),
              )
            : null,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 20,
                height: 24 / 20,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.inkMuted,
                fontSize: 13,
                height: 18 / 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line();
  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, thickness: 1, color: AppColors.outline);
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.bg,
    required this.fg,
    required this.value,
    this.label,
    this.danger = false,
    this.tabular = false,
    this.onTap,
  });

  final IconData icon;
  final Color bg, fg;
  final String? label;
  final String value;
  final bool danger, tabular;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final valueStyle = TextStyle(
      color: danger ? AppColors.error : AppColors.ink,
      fontSize: 15,
      height: 20 / 15,
      fontWeight: FontWeight.w700,
      fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
    );

    return InkWell(
      onTap: onTap,
      splashColor: danger ? AppColors.softRed : null,
      highlightColor: danger ? AppColors.softRed.withOpacity(0.4) : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: danger ? 14 : 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, size: 20, color: fg),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (label != null)
                      Text(
                        label!,
                        style: const TextStyle(
                          color: AppColors.inkMuted,
                          fontSize: 13,
                          height: 18 / 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    Text(value, style: valueStyle, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              if (onTap != null)
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: danger ? AppColors.error : AppColors.inkMuted,
                ),
            ],
          ),
        ),
      ),
    );
  }
}