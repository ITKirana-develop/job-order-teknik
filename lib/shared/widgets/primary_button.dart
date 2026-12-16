import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Tombol utama: pil navy, teks di tengah, lingkaran putih berpanah di kanan.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.loadingLabel = 'Memproses...',
  });

  final String label;
  final String loadingLabel;
  final bool loading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: Color(0x6B193A65),
            blurRadius: 24,
            spreadRadius: -8,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Material(
        color: AppColors.navy,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: loading ? null : onPressed,
          splashColor: AppColors.ink.withValues(alpha: 0.25),
          highlightColor: AppColors.ink.withValues(alpha: 0.15),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text(
                loading ? loadingLabel : label,
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  height: 20 / 15,
                ),
              ),
              Positioned(
                right: 24,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: AppColors.white,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: loading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.navy,
                          ),
                        )
                      : const Icon(
                          Icons.arrow_forward_rounded,
                          size: 16,
                          color: AppColors.navy,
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
