import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/image_helper.dart';

/// Template siap pakai untuk menaruh gambar Barcode / QRIS milik Admin.
/// Admin dapat mengunggah gambar QR langsung dari Admin Panel, atau menaruhnya
/// di `flutter_assets/images/qris.png`.
class QrPaymentTemplate extends StatelessWidget {
  final int amount;
  final String merchantName;
  final String nmid;
  final String imageData;
  final String assetPath;

  const QrPaymentTemplate({
    super.key,
    required this.amount,
    this.merchantName = 'B-serve Official (QRIS)',
    this.nmid = 'ID102026000000001',
    this.imageData = '',
    this.assetPath = 'flutter_assets/images/qris.png',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.35), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'QRIS',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.dark,
                  letterSpacing: 1.2,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.field,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Scan Semua E-Wallet & Bank',
                  style: TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            merchantName,
            style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.dark),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: ImageHelper.buildImageOrFallback(
              base64Data: imageData,
              width: 210,
              height: 210,
              fit: BoxFit.contain,
              fallback: Image.asset(
                assetPath,
                width: 210,
                height: 210,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Container(
                  width: 210,
                  height: 210,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.field.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.primary,
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.qr_code_2, size: 74, color: AppColors.dark),
                      const SizedBox(height: 4),
                      const Text(
                        'TEMPLATE BARCODE QR',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Upload lewat Admin atau:\n$assetPath',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 9.5, color: Colors.grey.shade700),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Total Tagihan: ${Formatters.rupiah(amount)}',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'NMID: $nmid • A01',
            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }
}
