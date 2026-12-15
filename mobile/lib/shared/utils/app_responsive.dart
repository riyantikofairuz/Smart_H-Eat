import 'package:flutter/material.dart';

enum AppWindowClass {
  compact,
  medium,
  expanded,
}

class AppResponsive {
  final double width;
  final double height;

  const AppResponsive({
    required this.width,
    required this.height,
  });

  factory AppResponsive.of(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return AppResponsive(width: size.width, height: size.height);
  }

  factory AppResponsive.fromConstraints(
    BoxConstraints constraints,
    BuildContext context,
  ) {
    final fallback = MediaQuery.sizeOf(context);
    final w = constraints.maxWidth.isFinite ? constraints.maxWidth : fallback.width;
    final h = constraints.maxHeight.isFinite ? constraints.maxHeight : fallback.height;
    return AppResponsive(width: w, height: h);
  }

  static const double compactMaxWidth = 600.0;
  static const double mediumMaxWidth = 840.0;
  static const double maxContentWidth = 1200.0;

  AppWindowClass get windowClass {
    if (width < compactMaxWidth) return AppWindowClass.compact;
    if (width < mediumMaxWidth) return AppWindowClass.medium;
    return AppWindowClass.expanded;
  }

  bool get isCompact => width < compactMaxWidth;
  bool get isVeryNarrow => width < 370.0;
  bool get isMedium => width >= compactMaxWidth && width < mediumMaxWidth;
  bool get isExpanded => width >= mediumMaxWidth;
  bool get isShortHeight => height < 720.0;

  double get horizontalPadding {
    if (isVeryNarrow) return 14.0;
    if (isCompact) return 16.0;
    if (isMedium) return 24.0;
    return 32.0;
  }

  int get gridColumns {
    if (width >= 1060.0) return 4;
    if (width >= 760.0) return 3;
    return 2;
  }

  double get gridCrossSpacing {
    if (isCompact) return 12.0;
    if (isMedium) return 20.0;
    return 24.0;
  }

  double get gridMainSpacing {
    if (isCompact) return 14.0;
    if (isMedium) return 18.0;
    return 22.0;
  }
}
