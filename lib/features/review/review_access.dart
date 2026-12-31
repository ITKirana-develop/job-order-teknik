// Lokasi: lib/features/review/review_access.dart
import '../../core/session/app_session.dart';
import '../job_order/job_order_service.dart';

/// true untuk Super Admin, Manager, dan Divisi Teknik: boleh melihat semua
/// review. Yang lain (pembuat JO biasa) hanya memberi review.
///
/// Dibaca dari role/divisi user yang login. Kalau ada yang salah masuk atau
/// keluar, ubah daftar kata di bawah.
bool bisaLihatSemuaReview() {
  final user = AppSession.instance.currentUser;
  final role = (user?.roleSlug ?? '').toLowerCase();
  final divisi = (user?.divisionName ?? '').toLowerCase();
  return role.contains('super') ||
      role.contains('manager') ||
      divisi.contains('teknik') ||
      divisi.contains('maintenance');
}

/// JO ini dibuat oleh user yang login? (dicocokkan lewat nama pembuat)
bool milikSaya(JobOrderRingkas j) {
  String rapi(String s) => s.trim().toLowerCase();
  final nama = rapi(AppSession.instance.currentUser?.name ?? '');
  return nama.isNotEmpty && rapi(j.pembuat) == nama;
}

bool sayaPengerja(JobOrderRingkas j) {
  String rapi(String s) => s.trim().toLowerCase();
  final nama = rapi(AppSession.instance.currentUser?.name ?? '');
  return nama.isNotEmpty &&
      j.teknisi.split(RegExp(r'[,;&]')).any((t) => rapi(t) == nama);
}