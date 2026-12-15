import 'package:flutter/material.dart';

import '../../shared/theme/app_theme.dart';
import '../../shared/utils/app_responsive.dart';

class OperatorBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int>? onTabSelected;
  final ValueChanged<int>? onTap;

  const OperatorBottomNav({
    super.key,
    required this.currentIndex,
    this.onTabSelected,
    this.onTap,
  });

  void _handleTap(int index) {
    if (onTap != null) {
      onTap!(index);
    } else if (onTabSelected != null) {
      onTabSelected!(index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final responsive = AppResponsive.of(context);
    final isCompact = responsive.isCompact;

    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.card,
        border: Border(
          top: BorderSide(color: AppTheme.hairline, width: 1.0),
        ),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: responsive.horizontalPadding,
        vertical: 8,
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Row(
              children: [
                Expanded(
                  child: _buildNavItem(
                    index: 0,
                    icon: Icons.grid_view_rounded,
                    label: 'Dashboard',
                    isCompact: isCompact,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildStokNavItem(
                    index: 1,
                    label: 'Stok',
                    isCompact: isCompact,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildNavItem(
                    index: 2,
                    icon: Icons.bar_chart_rounded,
                    label: 'Laporan',
                    isCompact: isCompact,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required String label,
    required bool isCompact,
  }) {
    final isSelected = currentIndex == index;
    Color iconColor = AppTheme.textMuted;
    if (isSelected) {
      iconColor = AppTheme.accent;
    }

    return _buildNavButtonContainer(
      index: index,
      label: label,
      isCompact: isCompact,
      isSelected: isSelected,
      iconWidget: Icon(icon, color: iconColor, size: 18),
    );
  }

  Widget _buildStokNavItem({
    required int index,
    required String label,
    required bool isCompact,
  }) {
    final isSelected = currentIndex == index;
    Color iconColor = AppTheme.textMuted;
    if (isSelected) {
      iconColor = AppTheme.accent;
    }

    return _buildNavButtonContainer(
      index: index,
      label: label,
      isCompact: isCompact,
      isSelected: isSelected,
      iconWidget: StokNavIcon(color: iconColor, size: 18),
    );
  }

  Widget _buildNavButtonContainer({
    required int index,
    required String label,
    required bool isCompact,
    required bool isSelected,
    required Widget iconWidget,
  }) {
    double itemHeight = 52.0;
    if (isCompact) {
      itemHeight = 48.0;
    }

    Color bgColor = Colors.transparent;
    Color borderColor = Colors.transparent;
    Color labelColor = AppTheme.textMuted;
    FontWeight labelWeight = FontWeight.w500;

    if (isSelected) {
      bgColor = AppTheme.accentSoft;
      borderColor = AppTheme.accentHairline;
      labelColor = AppTheme.accent;
      labelWeight = FontWeight.w600;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _handleTap(index),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: itemHeight,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: borderColor, width: 1.0),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              iconWidget,
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: AppTheme.sans(
                    size: 12,
                    weight: labelWeight,
                    color: labelColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class StokNavIcon extends StatelessWidget {
  final Color color;
  final double size;

  const StokNavIcon({
    super.key,
    required this.color,
    this.size = 18,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _StokNavIconPainter(color: color),
      ),
    );
  }
}

class _StokNavIconPainter extends CustomPainter {
  final Color color;

  _StokNavIconPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;

    final trayPath = Path()
      ..moveTo(w * 0.20, h * 0.32)
      ..lineTo(w * 0.16, h * 0.88)
      ..lineTo(w * 0.84, h * 0.88)
      ..lineTo(w * 0.84, h * 0.52);
    canvas.drawPath(trayPath, paint);

    canvas.drawLine(
      Offset(w * 0.28, h * 0.54),
      Offset(w * 0.74, h * 0.54),
      paint,
    );
    canvas.drawLine(
      Offset(w * 0.28, h * 0.70),
      Offset(w * 0.74, h * 0.70),
      paint,
    );

    final tabPath = Path()
      ..moveTo(w * 0.48, h * 0.14)
      ..lineTo(w * 0.48, h * 0.32)
      ..lineTo(w * 0.80, h * 0.32);
    canvas.drawPath(tabPath, paint);
  }

  @override
  bool shouldRepaint(covariant _StokNavIconPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
