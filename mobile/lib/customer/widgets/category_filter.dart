import 'package:flutter/material.dart';

import '../../shared/utils/app_responsive.dart';
import '../../shared/theme/app_theme.dart';

class CategoryFilter extends StatelessWidget {
  final List<String> categories;
  final String selectedCategory;
  final ValueChanged<String> onCategorySelected;

  const CategoryFilter({
    super.key,
    required this.categories,
    required this.selectedCategory,
    required this.onCategorySelected,
  });

  Widget _buildTab({
    required String category,
    required bool isSelected,
    required bool isCompact,
    bool expandFill = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onCategorySelected(category),
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          height: isCompact ? 36 : 40,
          padding: expandFill
              ? const EdgeInsets.symmetric(horizontal: 12)
              : EdgeInsets.symmetric(horizontal: isCompact ? 16 : 20),
          decoration: BoxDecoration(
            color: isSelected ? CustomerTheme.accent : CustomerTheme.card,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected
                  ? CustomerTheme.accent
                  : CustomerTheme.hairlineStrong,
              width: 1.0,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            category,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: CustomerTheme.sans(
              size: isCompact ? 13 : 14,
              weight: isSelected ? FontWeight.w600 : FontWeight.w500,
              color: isSelected ? Colors.white : CustomerTheme.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final responsive = AppResponsive.fromConstraints(constraints, context);
        final hPad = responsive.horizontalPadding;
        final totalLabelChars = categories.fold<int>(
          0,
          (sum, c) => sum + c.length,
        );
        final canFitEqualRow =
            !responsive.isCompact &&
            categories.isNotEmpty &&
            categories.length <= 5 &&
            totalLabelChars <= 40;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 8),
              child: Text(
                'Kategori makanan',
                style: CustomerTheme.sans(
                  size: 13,
                  weight: FontWeight.w500,
                  color: CustomerTheme.textMuted,
                ),
              ),
            ),
            if (canFitEqualRow)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: hPad),
                child: Row(
                  children: [
                    for (int i = 0; i < categories.length; i++)
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(left: i == 0 ? 0 : 8),
                          child: _buildTab(
                            category: categories[i],
                            isSelected: categories[i] == selectedCategory,
                            isCompact: false,
                            expandFill: true,
                          ),
                        ),
                      ),
                  ],
                ),
              )
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.symmetric(horizontal: hPad),
                child: Row(
                  children: [
                    for (int i = 0; i < categories.length; i++)
                      Padding(
                        padding: EdgeInsets.only(left: i == 0 ? 0 : 8),
                        child: _buildTab(
                          category: categories[i],
                          isSelected: categories[i] == selectedCategory,
                          isCompact: responsive.isCompact,
                        ),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
