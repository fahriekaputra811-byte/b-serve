import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../models/service_category.dart';

class CategoryTile extends StatelessWidget {
  final ServiceCategory category;
  final VoidCallback onTap;
  const CategoryTile({super.key, required this.category, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.field,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(category.icon, size: 36, color: AppColors.primary),
            const SizedBox(height: 6),
            Text(category.name,
                style: const TextStyle(fontSize: 12, color: AppColors.primary)),
          ],
        ),
      ),
    );
  }
}
