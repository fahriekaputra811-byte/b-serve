import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

class RecommendationCard extends StatelessWidget {
  final String imagePath;
  final String title;
  final String price;
  final String rating;
  final VoidCallback onTap;

  const RecommendationCard({
    super.key,
    this.imagePath = 'flutter_assets/images/logo.jpeg', // Langsung diarahkan ke file logo.jpg kamu
    this.title = 'Desain Logo Minimalis',
    this.price = 'Mulai dari Rp 25.000',
    this.rating = '⭐ 4.9 (50)',
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.field,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            // Menampilkan gambar dari folder assets
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                imagePath,
                width: 56,
                height: 56,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  // Fallback jika file gambar belum ada atau salah ketik path-nya
                  return Container(
                    width: 56,
                    height: 56,
                    color: AppColors.primary.withOpacity(0.2),
                    child: const Icon(Icons.image_not_supported, size: 24),
                  );
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(price),
                  const SizedBox(height: 2),
                  Text(rating),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.primary),
          ],
        ),
      ),
    );
  }
}