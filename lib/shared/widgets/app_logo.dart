import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Logo aplikasi. Dipakai di splash dan login supaya selalu sama.
///
/// Ganti [Icon] dengan logo asli kalau sudah ada:
/// Image.asset('assets/images/logo.png', width: size * 0.62)
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 96,
    this.radius = 24,
    this.iconSize = 48,
    this.elevated = false,
  });

  final double size;
  final double radius;
  final double iconSize;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: elevated
            ? const [
                BoxShadow(
                  color: Color(0x47141413),
                  blurRadius: 32,
                  spreadRadius: -10,
                  offset: Offset(0, 16),
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: Icon(Icons.handyman_rounded, size: iconSize, color: AppColors.navy),
    );
  }
}
