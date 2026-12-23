import 'package:flutter/material.dart';

/// Halaman biasa (buka detail, daftar, login): membesar sedikit (zoom).
Route<T> fadeRoute<T>(Widget page) => _route<T>(
      page,
      (animation, child) => ScaleTransition(
        scale: Tween(begin: 0.92, end: 1.0).animate(animation),
        child: child,
      ),
    );

/// Menu bar bawah (Review, Notif, Profil): naik dari bawah.
Route<T> tabRoute<T>(Widget page) => _route<T>(
      page,
      (animation, child) => SlideTransition(
        position: Tween(begin: const Offset(0, 0.12), end: Offset.zero)
            .animate(animation),
        child: child,
      ),
    );

Route<T> _route<T>(
  Widget page,
  Widget Function(Animation<double> animation, Widget child) gerak,
) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 220),
    reverseTransitionDuration: const Duration(milliseconds: 160),
    pageBuilder: (_, __, ___) => page,
    transitionsBuilder: (_, animation, __, child) => FadeTransition(
      // Pudarnya hanya di awal, supaya tidak tampak berbayang.
      opacity: CurvedAnimation(parent: animation, curve: const Interval(0, 0.4)),
      child: gerak(
        CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
        child,
      ),
    ),
  );
}
