import 'package:flutter/material.dart';
import 'package:campus_kart/src/core/constants/app_colors.dart';

class CampusCategoryItem {
  const CampusCategoryItem({
    required this.label,
    required this.icon,
    required this.accent,
  });

  final String label;
  final IconData icon;
  final Color accent;
}

const List<CampusCategoryItem> kCampusCategories = [
  CampusCategoryItem(
    label: 'All',
    icon: Icons.grid_view_rounded,
    accent: Color(0xFF0F172A),
  ),
  CampusCategoryItem(
    label: 'Books',
    icon: Icons.menu_book_rounded,
    accent: Color(0xFF2563EB),
  ),
  CampusCategoryItem(
    label: 'Electronics',
    icon: Icons.devices_rounded,
    accent: Color(0xFF1D4ED8),
  ),
  CampusCategoryItem(
    label: 'Lab Gear',
    icon: Icons.science_outlined,
    accent: Color(0xFF059669),
  ),
  CampusCategoryItem(
    label: 'Hostel Essentials',
    icon: Icons.light_outlined,
    accent: Color(0xFFD97706),
  ),
  CampusCategoryItem(
    label: 'Cycles & Sports',
    icon: Icons.pedal_bike_rounded,
    accent: Color(0xFF0284C7),
  ),
  CampusCategoryItem(
    label: 'Clothing',
    icon: Icons.checkroom_rounded,
    accent: Color(0xFF475569),
  ),
  CampusCategoryItem(
    label: 'Furniture',
    icon: Icons.chair_outlined,
    accent: Color(0xFF334155),
  ),
];

class CategoryFilterBar extends StatelessWidget {
  const CategoryFilterBar({
    super.key,
    required this.selectedCategory,
    required this.onCategorySelected,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
  });

  final String selectedCategory;
  final ValueChanged<String> onCategorySelected;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: padding,
        itemCount: kCampusCategories.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final item = kCampusCategories[index];
          final isSelected = selectedCategory == item.label;

          return InkWell(
            onTap: () {
              onCategorySelected(
                isSelected && item.label != 'All' ? 'All' : item.label,
              );
            },
            borderRadius: BorderRadius.circular(20),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF0F172A) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected
                      ? const Color(0xFF0F172A)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    item.icon,
                    size: 15,
                    color: isSelected ? Colors.white : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    item.label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w600,
                      color: isSelected
                          ? Colors.white
                          : const Color(0xFF334155),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
