import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

enum AppTab { home, review, notif, profile }

/// Navigasi bawah mengambang (pill navy, 4 tab).
/// Gaya mengikuti halaman "Job Order yang Saya Buat": tinggi 60,
/// ikon dan label putih, tab aktif ditandai pil biru, titik biru kecil di
/// ikon Notif jika ada tugas.
class AppBottomBar extends StatelessWidget {
  const AppBottomBar({
    super.key,
    this.current,
    this.onHome,
    this.onReview,
    this.onNotif,
    this.onProfile,
    this.hasUnreadNotif = true,
  });

  /// Tab yang sedang dibuka. Kosongkan di halaman yang bukan salah satu tab
  /// (misalnya daftar JO), maka tidak ada tab yang ditandai.
  final AppTab? current;
  final VoidCallback? onHome;
  final VoidCallback? onReview;
  final VoidCallback? onNotif;
  final VoidCallback? onProfile;

  /// Titik biru kecil di ikon Notif.
  final bool hasUnreadNotif;

  @override
  Widget build(BuildContext context) {
    final items = <_Item>[
      _Item(
        icon: Icons.home_outlined,
        label: 'Beranda',
        active: current == AppTab.home,
        onTap: onHome,
      ),
      _Item(
        icon: Icons.star_border,
        label: 'Review',
        active: current == AppTab.review,
        onTap: onReview,
      ),
      _Item(
        icon: Icons.notifications_none,
        label: 'Notif',
        active: current == AppTab.notif,
        showDot: hasUnreadNotif,
        onTap: onNotif,
      ),
      _Item(
        icon: Icons.person_outline,
        label: 'Profil',
        active: current == AppTab.profile,
        onTap: onProfile,
      ),
    ];

    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        height: 60,
        child: Material(
          color: AppColors.navy,
          borderRadius: BorderRadius.circular(30),
          child: Row(children: [for (final item in items) Expanded(child: item)]),
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
    this.showDot = false,
  });

  final IconData icon;
  final String label;
  final bool active;
  final bool showDot;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // Tab aktif: pil biru dengan ikon dan label gelap. Lainnya putih.
    final color = active ? AppColors.ink : Colors.white;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 5),
      child: Material(
        color: active ? AppColors.blue : Colors.transparent,
        borderRadius: BorderRadius.circular(25),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(icon, color: color, size: 20),
                  if (showDot)
                    Positioned(
                      right: -3,
                      top: -3,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: active ? AppColors.navy : AppColors.blue,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: active ? AppColors.blue : AppColors.navy,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}