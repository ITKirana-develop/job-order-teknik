import 'package:flutter/material.dart';

/// Transisi standar antar-halaman besar (splash → login → beranda → keluar).
/// Dipakai di semua tempat supaya perpindahan terasa seragam.
Route<T> fadeRoute<T>(
  Widget page, {
  Duration duration = const Duration(milliseconds: 450),
}) {
  return PageRouteBuilder<T>(
    transitionDuration: duration,
    pageBuilder: (_, __, ___) => page,
    transitionsBuilder: (_, animation, __, child) =>
        FadeTransition(opacity: animation, child: child),
  );
}
