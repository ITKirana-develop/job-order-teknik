// Lokasi: lib/features/review/review_jo_section.dart
import 'package:flutter/material.dart';

import '../job_order/job_order_service.dart';
import 'review_access.dart';
import 'review_data.dart';
import 'review_page.dart';

/// Bagian review di kartu daftar Job Order yang sudah selesai.
/// Siapa boleh menilai dan melihat diputuskan oleh server.
class ReviewJoSection extends StatefulWidget {
  const ReviewJoSection({super.key, required this.jo});

  final JobOrderRingkas jo;

  @override
  State<ReviewJoSection> createState() => _ReviewJoSectionState();
}

class _ReviewJoSectionState extends State<ReviewJoSection> {
  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void didUpdateWidget(ReviewJoSection lama) {
    super.didUpdateWidget(lama);
    if (lama.jo != widget.jo) _muat();
  }

  void _muat() {
    if (widget.jo.status == 'completed') ReviewStore.instance.muat(widget.jo);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.jo.status != 'completed') return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: ReviewStore.instance,
      builder: (context, _) {
        final data = ReviewStore.instance.untuk(widget.jo.id);
        if (data == null) return const SizedBox.shrink();

        final saya = data.punyaSaya;
        final tampil = [if (saya.sudah) saya, ...data.dariOrangLain];

        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (data.bolehReview && !saya.sudah)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFF5A623),
                  foregroundColor: const Color(0xFF141413),
                  minimumSize: const Size.fromHeight(46),
                  shape: const StadiumBorder(),
                ),
                onPressed: () => tampilkanFormReview(context, saya),
                icon: const Icon(Icons.star_rounded, size: 20),
                label: const Text('Pekerjaan selesai · Beri review',
                    style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          if (data.teknisi && tampil.isEmpty) const Text('Belum ada review'),
          for (final e in tampil)
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) =>
                        ReviewPage(canSeeIncoming: bisaLihatSemuaReview())),
              ),
              child: _kartu(e, identical(e, saya)),
            ),
        ]);
      },
    );
  }

  Widget _kartu(ReviewItem e, bool milik) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 4, bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(milik ? 'Review Anda' : 'Review dari ${e.pemberi ?? '-'}',
              style: const TextStyle(fontSize: 11, color: Color(0xFF5B6272))),
          const SizedBox(height: 4),
          Row(children: [
            for (var i = 1; i <= 5; i++)
              Icon(
                  i <= e.rating!
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  size: 18,
                  color: i <= e.rating!
                      ? const Color(0xFFF5B301)
                      : const Color(0xFFC9C6BD)),
            const SizedBox(width: 8),
            Text('${e.rating}.0',
                style:
                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
          ]),
          if (e.pesan != null) ...[
            const SizedBox(height: 4),
            Text('"${e.pesan}"', style: const TextStyle(fontSize: 12.5)),
          ],
        ]),
      );
}