import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

class PromoBanner extends StatelessWidget {
  final VoidCallback onTap;
  const PromoBanner({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Jasa Desain Grafis',
              style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          const Text('Mulai dari Rp 25.000', style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: onTap,
            style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
            child: const Text('Lihat Sekarang >'),
          ),
        ],
      ),
    );
  }
}
