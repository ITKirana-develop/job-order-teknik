// Lokasi: lib/features/review/review_jo_section.dart
import 'package:flutter/material.dart';

import '../job_order/job_order_service.dart';
import 'review_access.dart';
import 'review_data.dart';
import 'review_page.dart';

/// Bagian kecil di kartu daftar Job Order milik pembuat:
/// - JO selesai dan belum dinilai: tombol "Beri review"
/// - JO yang sudah dinilai: review dari dirinya sendiri
/// Tidak menampilkan apa pun jika JO belum selesai atau bukan miliknya.
class ReviewJoSection extends StatelessWidget {
  const ReviewJoSection({super.key, required this.jo});

  final JobOrderRingkas jo;

  @override
  Widget build(BuildContext context) {
    if (jo.status != 'completed' || !milikSaya(jo)) {
      return const SizedBox.shrink();
    }
    return ListenableBuilder(
      listenable: ReviewStore.instance,
      builder: (context, _) {
        final e = ReviewStore.instance.untuk(jo);

        if (!e.sudah) {
          return Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 4),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFF5A623),
                foregroundColor: const Color(0xFF141413),
                minimumSize: const Size.fromHeight(46),
                shape: const StadiumBorder(),
              ),
              onPressed: () => tampilkanFormReview(context, e),
              icon: const Icon(Icons.star_rounded, size: 20),
              label: const Text('Pekerjaan selesai · Beri review',
                  style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          );
        }

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 4, bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Review Anda',
                style: TextStyle(fontSize: 11, color: Color(0xFF5B6272))),
            const SizedBox(height: 4),
            Row(children: [
              for (var i = 1; i <= 5; i++)
                Icon(i <= e.rating! ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: 18,
                    color: i <= e.rating! ? const Color(0xFFF5B301) : const Color(0xFFC9C6BD)),
              const SizedBox(width: 8),
              Text('${e.rating}.0',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
            ]),
            if (e.pesan != null) ...[
              const SizedBox(height: 4),
              Text('"${e.pesan}"', style: const TextStyle(fontSize: 12.5)),
            ],
          ]),
        );
      },
    );
  }
}