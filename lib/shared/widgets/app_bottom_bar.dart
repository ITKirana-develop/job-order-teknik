import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

enum AppTab { home, review, notif, profile }

/// Navigasi bawah mengambang (pill navy, 4 tab).
/// Mengikuti desain HTML: tab aktif = pill biru, label 12px bold.
class AppBottomBar extends StatelessWidget {
  const AppBottomBar({
    super.key,
    required this.current,
    this.onHome,
    this.onReview,
    this.onNotif,
    this.onProfile,
    this.hasUnreadNotif = true,
  });

  final AppTab current;
  final VoidCallback? onHome;
  final VoidCallback? onReview;
  final VoidCallback? onNotif;
  final VoidCallback? onProfile;

  /// Titik biru kecil di ikon Notif.
  final bool hasUnreadNotif;

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[
      _Item(
        icon: Icons.home_outlined,
        label: 'Beranda',
        active: current == AppTab.home,
        onTap: onHome,
      ),
      _Item(
        icon: Icons.star_outline_rounded,
        label: 'Review',
        active: current == AppTab.review,
        onTap: onReview,
      ),
      _Item(
        icon: Icons.notifications_none_rounded,
        label: 'Notif',
        active: current == AppTab.notif,
        showDot: hasUnreadNotif,
        onTap: onNotif,
      ),
      _Item(
        icon: Icons.person_outline_rounded,
        label: 'Profil',
        active: current == AppTab.profile,
        onTap: onProfile,
      ),
    ];

    return SafeArea(
      top: false,
      child: Padding(
        // bottom-4 + left/right 16
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 358),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.navy,
                borderRadius: BorderRadius.circular(999),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x61141413), // rgba(20,20,19,.38)
                    blurRadius: 32,
                    spreadRadius: -8,
                    offset: Offset(0, 14),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    for (var i = 0; i < items.length; i++) ...[
                      if (i > 0) const SizedBox(width: 4),
                      Expanded(child: items[i]),
                    ],
                  ],
                ),
              ),
            ),
          ),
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
    final color = active ? AppColors.ink : AppColors.surfaceContainer;

    return Material(
      color: active ? AppColors.blue : Colors.transparent,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: active ? null : onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(icon, size: 20, color: color),
                    if (showDot)
                      Positioned(
                        right: -3,
                        top: -3,
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: AppColors.blue,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.navy, width: 2),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    color: color,
                    fontSize: 12,
                    height: 14 / 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}