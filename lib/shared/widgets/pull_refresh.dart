// lib/shared/widgets/pull_refresh.dart
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Tarik ke bawah untuk memuat ulang, dipakai di semua halaman.
/// [child] harus bisa di-scroll (ListView, CustomScrollView, dan sejenisnya).
class PullRefresh extends StatelessWidget {
  const PullRefresh({super.key, required this.onRefresh, required this.child});

  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      color: AppColors.blue,
      backgroundColor: Colors.white,
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(
          // Tetap bisa ditarik walau isinya sedikit. Clamping wajib ada:
          // tanpa itu isi halaman bisa tergeser jauh dan tidak kembali.
          physics: const AlwaysScrollableScrollPhysics(
              parent: ClampingScrollPhysics()),
          // Matikan efek melar Android, supaya kartu tidak memanjang.
          overscroll: false,
          // Mouse ikut bisa menarik, untuk uji coba di browser.
          dragDevices: PointerDeviceKind.values.toSet(),
        ),
        child: child,
      ),
    );
  }
}