// Lokasi: lib/features/job_order/job_order_detail_loader.dart
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'job_order_detail_page.dart';
import 'job_order_service.dart';

/// Mengambil data detail dulu, lalu menampilkan JobOrderDetailPage.
class JobOrderDetailLoader extends StatefulWidget {
  const JobOrderDetailLoader({super.key, required this.id});

  final int id;

  @override
  State<JobOrderDetailLoader> createState() => _JobOrderDetailLoaderState();
}

class _JobOrderDetailLoaderState extends State<JobOrderDetailLoader> {
  late Future<JobOrderDetail> _data =
      JobOrderService.instance.ambilDetail(widget.id);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<JobOrderDetail>(
      future: _data,
      builder: (context, snapshot) {
        final selesai = snapshot.connectionState == ConnectionState.done;
        if (selesai && snapshot.hasData) {
          return JobOrderDetailPage(detail: snapshot.data);
        }
        return Scaffold(
          backgroundColor: AppColors.warmConcrete,
          appBar: AppBar(title: const Text('Detail Job Order')),
          body: Center(
            child: !selesai
                ? const CircularProgressIndicator()
                : Column(mainAxisSize: MainAxisSize.min, children: [
                    Text('${snapshot.error}', textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => setState(() {
                        _data =
                            JobOrderService.instance.ambilDetail(widget.id);
                      }),
                      child: const Text('Coba lagi'),
                    ),
                  ]),
          ),
        );
      },
    );
  }
}
