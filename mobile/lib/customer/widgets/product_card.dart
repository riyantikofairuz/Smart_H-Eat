import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../shared/utils/app_responsive.dart';
import '../../shared/theme/app_theme.dart';
import '../models/product_model.dart';

class ProductCard extends StatelessWidget {
  final ProductItem product;
  final VoidCallback onSelect;

  const ProductCard({super.key, required this.product, required this.onSelect});

  static double calculateMainAxisExtent(
    AppResponsive responsive,
    double gridWidth, {
    double textScale = 1.0,
  }) {
    final cols = responsive.gridColumns;
    final totalSpacing = responsive.gridCrossSpacing * (cols - 1);
    final cardWidth = math.max(120.0, (gridWidth - totalSpacing) / cols);
    final imageRatio = responsive.isCompact ? 1.48 : 1.65;
    final imageHeight = cardWidth / imageRatio;
    final clampedTextScale = textScale.clamp(1.0, 1.35);
    final infoBase = responsive.isCompact ? 104.0 : 116.0;
    return imageHeight + (infoBase * clampedTextScale);
  }

  Widget _buildImage(String path) {
    Widget fallback() => Container(
      color: CustomerTheme.surfaceRaised,
      child: const Center(
        child: Icon(
          Icons.restaurant_outlined,
          size: 28,
          color: CustomerTheme.textMuted,
        ),
      ),
    );

    if (path.trim().isEmpty) {
      return fallback();
    }
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return Image.network(
        path,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback(),
      );
    }
    return Image.asset(
      path,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => fallback(),
    );
  }

  Widget _buildImageStack(bool outOfStock) {
    return Stack(
      fit: StackFit.expand,
      children: [
        _buildImage(product.imagePath),
        if (outOfStock)
          Container(
            color: Colors.black.withValues(alpha: 0.48),
            alignment: Alignment.center,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: CustomerTheme.card,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'Stok Habis',
                style: CustomerTheme.sans(
                  size: 12,
                  weight: FontWeight.w600,
                  color: CustomerTheme.danger,
                ),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final outOfStock = product.isOutOfStock;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompactCard =
            constraints.maxWidth.isFinite && constraints.maxWidth < 210.0;
        final hasBoundedHeight = constraints.maxHeight.isFinite;
        const radius = 16.0;
        final pad = isCompactCard ? 12.0 : 16.0;
        final titleFontSize = isCompactCard ? 14.0 : 16.0;
        final priceFontSize = isCompactCard ? 14.0 : 20.0;
        final btnSize = isCompactCard ? 32.0 : 36.0;

        final imageArea = ClipRRect(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(radius - 1),
          ),
          child: hasBoundedHeight
              ? _buildImageStack(outOfStock)
              : AspectRatio(
                  aspectRatio: 1.6,
                  child: _buildImageStack(outOfStock),
                ),
        );

        return Opacity(
          opacity: outOfStock ? 0.56 : 1.0,
          child: Container(
            decoration: BoxDecoration(
              color: CustomerTheme.card,
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: CustomerTheme.hairline, width: 1.0),
              boxShadow: CustomerTheme.cardShadow,
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: outOfStock ? null : onSelect,
                borderRadius: BorderRadius.circular(radius),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: hasBoundedHeight
                      ? MainAxisSize.max
                      : MainAxisSize.min,
                  children: [
                    if (hasBoundedHeight)
                      Expanded(child: imageArea)
                    else
                      imageArea,
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        pad,
                        isCompactCard ? 8 : 12,
                        pad,
                        isCompactCard ? 12 : 12,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: isCompactCard ? 34 : 38,
                            ),
                            child: Text(
                              product.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: CustomerTheme.display(
                                size: titleFontSize,
                                weight: FontWeight.w600,
                                color: CustomerTheme.textPrimary,
                                height: 1.25,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      product.formattedPrice,
                                      maxLines: 1,
                                      style: CustomerTheme.display(
                                        size: priceFontSize,
                                        weight: FontWeight.w600,
                                        color: CustomerTheme.accent,
                                        tabular: true,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Container(
                                width: btnSize,
                                height: btnSize,
                                decoration: BoxDecoration(
                                  color: CustomerTheme.surfaceSubtle,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: CustomerTheme.hairline,
                                  ),
                                ),
                                child: const Center(
                                  child: Icon(
                                    Icons.arrow_forward_rounded,
                                    color: CustomerTheme.textPrimary,
                                    size: 16,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
