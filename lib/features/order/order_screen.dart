import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/image_helper.dart';
import '../../models/order_model.dart';
import '../../models/service_category.dart';
import '../../services/auth_service.dart';
import '../../services/dispute_service.dart';
import '../../services/order_service.dart';
import '../../services/review_service.dart';
import '../payment/payment_screen.dart';
import 'order_form_screen.dart';

/// Tab "Pesanan": daftar pesanan user dengan filter status, konfirmasi selesai,
/// komplain (masa perlindungan 3x24 jam), dan pemberian rating.
class OrderScreen extends StatefulWidget {
  const OrderScreen({super.key});

  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen> {
  static const _filters = [
    'Semua',
    'Menunggu',
    'In Progress',
    'Waiting for Buyer Confirmation',
    'Selesai',
    'Disputed',
    'Dibatalkan',
  ];
  String _selectedFilter = 'Semua';

  @override
  void initState() {
    super.initState();
    ReviewService.instance.load();
    DisputeService.instance.load();
  }

  static Color statusColor(String s) => switch (s) {
        'In Progress' || 'Diproses' => Colors.orange,
        'Waiting for Buyer Confirmation' => Colors.blue,
        'Selesai' => Colors.green,
        'Disputed' => Colors.deepOrange,
        'Dibatalkan' => Colors.red,
        _ => AppColors.primary,
      };

  Future<void> _confirmCancel(BuildContext context, OrderModel o) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Batalkan pesanan?'),
        content: Text('${o.service} (${o.package}) akan dibatalkan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Tidak')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Ya')),
        ],
      ),
    );
    if (ok == true) await OrderService.instance.cancel(o.id);
  }

  Future<void> _showRatingDialog(BuildContext context, OrderModel o) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _RatingDialog(order: o),
    );
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Terima kasih! Ulasan Anda berhasil disimpan.')),
      );
    }
  }

  Future<void> _showDisputeDialog(BuildContext context, OrderModel o) async {
    final email = await AuthService.instance.currentEmail() ?? '';
    if (!context.mounted) return;
    final submitted = await showDialog<bool>(
      context: context,
      builder: (_) => _DisputeDialog(order: o, buyerId: email),
    );
    if (submitted == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Laporan komplain berhasil dikirim ke Seller & Admin.')),
      );
    }
  }

  void _showOrderDetail(BuildContext context, OrderModel o) {
    final hasReview = ReviewService.instance.hasReviewedOrder(o.id);
    final dispute = DisputeService.instance.byOrder(o.id);
    final canReport = dispute == null &&
        (o.status == 'Waiting for Buyer Confirmation' ||
            (o.status == 'Selesai' && o.isWithinProtectionPeriod));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${o.service} • ${o.package}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.dark,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor(o.status).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      o.status,
                      style: TextStyle(
                        color: statusColor(o.status),
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text('ID: #${o.id} • Penyedia: ${o.sellerName}',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
              const SizedBox(height: 12),
              const Text('Deskripsi Kebutuhan', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(o.note),
              if (o.deliveryNote.isNotEmpty) ...[
                const SizedBox(height: 10),
                const Text('Hasil Pekerjaan Seller',
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.teal)),
                const SizedBox(height: 4),
                Text(o.deliveryNote),
              ],
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Deadline: ${o.deadline}'),
                  Text(
                    Formatters.rupiah(o.total),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Pembayaran: ${o.paymentMethod} (${o.paymentStatus})',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
              ),
              if (o.status == 'Selesai' && o.isWithinProtectionPeriod) ...[
                const SizedBox(height: 4),
                const Text(
                  'Masa perlindungan buyer 3x24 jam aktif.',
                  style: TextStyle(fontSize: 11, color: Colors.teal),
                ),
              ],
              if (dispute != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Status Komplain: ${dispute.status}'
                    '${dispute.resolution.isNotEmpty ? ' • Keputusan: ${dispute.resolution}' : ''}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (o.status == 'Menunggu' && o.paymentStatus == 'Belum Dibayar')
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(sheetCtx);
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => PaymentScreen(order: o)),
                        );
                      },
                      icon: const Icon(Icons.payment),
                      label: const Text('Bayar Sekarang'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  if (o.status == 'Waiting for Buyer Confirmation')
                    ElevatedButton.icon(
                      onPressed: () async {
                        await OrderService.instance.confirmCompletedByBuyer(o.id);
                        if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                      },
                      icon: const Icon(Icons.check_circle),
                      label: const Text('Konfirmasi Selesai'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  if (canReport)
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(sheetCtx);
                        _showDisputeDialog(context, o);
                      },
                      icon: const Icon(Icons.report_problem_outlined, size: 18),
                      label: const Text('Laporkan Masalah'),
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.deepOrange),
                    ),
                  if (o.status == 'Selesai' && !hasReview)
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(sheetCtx);
                        _showRatingDialog(context, o);
                      },
                      icon: const Icon(Icons.star),
                      label: const Text('Beri Rating'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.amber.shade700,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  if (o.status == 'Menunggu')
                    OutlinedButton(
                      onPressed: () async {
                        Navigator.pop(sheetCtx);
                        await _confirmCancel(context, o);
                      },
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                      child: const Text('Batalkan'),
                    ),
                  if (o.status == 'Selesai' || o.status == 'Dibatalkan')
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(sheetCtx);
                        final cat = ServiceCategory.all.firstWhere(
                          (c) => c.name == o.service,
                          orElse: () => ServiceCategory.all.first,
                        );
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => OrderFormScreen(
                              category: cat,
                              serviceId: o.serviceId,
                              sellerId: o.sellerId,
                              sellerName: o.sellerName,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Pesan Lagi'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        OrderService.instance,
        ReviewService.instance,
        DisputeService.instance,
      ]),
      builder: (context, _) {
        final allOrders = OrderService.instance.orders;
        final orders = _selectedFilter == 'Semua'
            ? allOrders
            : allOrders.where((o) => o.status == _selectedFilter).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Text('Pesanan Saya',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.dark)),
            ),
            SizedBox(
              height: 44,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                scrollDirection: Axis.horizontal,
                itemCount: _filters.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final f = _filters[i];
                  return ChoiceChip(
                    label: Text(f),
                    selected: _selectedFilter == f,
                    selectedColor: AppColors.accent.withValues(alpha: 0.4),
                    onSelected: (_) => setState(() => _selectedFilter = f),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: orders.isEmpty
                  ? Center(
                      child: Text(
                        _selectedFilter == 'Semua'
                            ? 'Belum ada pesanan'
                            : 'Tidak ada pesanan dengan status $_selectedFilter',
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(20),
                      itemCount: orders.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (_, i) {
                        final o = orders[i];
                        return InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => _showOrderDetail(context, o),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.field,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text('${o.service} • ${o.package}',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold, color: AppColors.primary)),
                                    ),
                                    Text(o.status,
                                        style: TextStyle(
                                            color: statusColor(o.status),
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12)),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(o.note, maxLines: 2, overflow: TextOverflow.ellipsis),
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('Deadline: ${o.deadline}'),
                                    Text(Formatters.rupiah(o.total),
                                        style: const TextStyle(fontWeight: FontWeight.bold)),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Pembayaran: ${o.paymentMethod} • ${o.paymentStatus}',
                                  style: const TextStyle(fontSize: 12, color: AppColors.dark),
                                ),
                                if (o.status == 'Menunggu')
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      if (o.paymentStatus == 'Belum Dibayar')
                                        TextButton(
                                          onPressed: () => Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                                builder: (_) => PaymentScreen(order: o)),
                                          ),
                                          child: const Text('Bayar Sekarang'),
                                        ),
                                      TextButton(
                                        onPressed: () => _confirmCancel(context, o),
                                        child: const Text('Batalkan',
                                            style: TextStyle(color: Colors.red)),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _RatingDialog extends StatefulWidget {
  final OrderModel order;
  const _RatingDialog({required this.order});

  @override
  State<_RatingDialog> createState() => _RatingDialogState();
}

class _RatingDialogState extends State<_RatingDialog> {
  int _rating = 5;
  final _commentCtrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Beri Rating & Ulasan'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (i) {
              final star = i + 1;
              return IconButton(
                icon: Icon(
                  star <= _rating ? Icons.star : Icons.star_border,
                  color: Colors.amber.shade700,
                  size: 32,
                ),
                onPressed: () => setState(() => _rating = star),
              );
            }),
          ),
          TextField(
            controller: _commentCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Tulis pengalaman Anda dengan layanan ini...',
              border: OutlineInputBorder(),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
        ElevatedButton(
          onPressed: () async {
            final err = await ReviewService.instance.addReview(
              order: widget.order,
              rating: _rating,
              comment: _commentCtrl.text,
            );
            if (!context.mounted) return;
            if (err != null) {
              setState(() => _error = err);
              return;
            }
            Navigator.pop(context, true);
          },
          child: const Text('Kirim Ulasan'),
        ),
      ],
    );
  }
}

class _DisputeDialog extends StatefulWidget {
  final OrderModel order;
  final String buyerId;
  const _DisputeDialog({required this.order, required this.buyerId});

  @override
  State<_DisputeDialog> createState() => _DisputeDialogState();
}

class _DisputeDialogState extends State<_DisputeDialog> {
  static const _reasons = [
    'Hasil tidak sesuai deskripsi',
    'Kualitas pekerjaan kurang memuaskan',
    'Pekerjaan belum lengkap',
    'Lainnya',
  ];

  String _reason = _reasons.first;
  final _descCtrl = TextEditingController();
  String? _evidenceBase64;
  String? _error;

  @override
  void dispose() {
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Laporkan Masalah'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _reason,
              isExpanded: true,
              items: _reasons
                  .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _reason = v);
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _descCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Jelaskan masalah secara detail...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () async {
                final res = await ImageHelper.pickFromGallery();
                if (!mounted) return;
                if (res.error != null) {
                  setState(() => _error = res.error);
                  return;
                }
                if (res.base64Data != null) {
                  setState(() => _evidenceBase64 = res.base64Data);
                }
              },
              icon: const Icon(Icons.upload_file),
              label: Text(_evidenceBase64 == null ? 'Unggah Bukti (Opsional)' : 'Bukti Terlampir ✓'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
        ElevatedButton(
          onPressed: () async {
            if (_descCtrl.text.trim().length < 10) {
              setState(() => _error = 'Jelaskan masalah minimal 10 karakter');
              return;
            }
            final err = await DisputeService.instance.submitDispute(
              order: widget.order,
              buyerId: widget.buyerId,
              reason: _reason,
              description: _descCtrl.text,
              evidenceBase64: _evidenceBase64,
            );
            if (!context.mounted) return;
            if (err != null) {
              setState(() => _error = err);
              return;
            }
            Navigator.pop(context, true);
          },
          child: const Text('Kirim Laporan'),
        ),
      ],
    );
  }
}
