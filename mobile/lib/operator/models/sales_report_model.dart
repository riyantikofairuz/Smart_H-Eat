enum SalesPeriod {
  daily,
  weekly,
  monthly,
}

class SalesDailyTrend {
  final String dayName;
  final int count;
  final bool isPeak;

  SalesDailyTrend({
    required this.dayName,
    required this.count,
    this.isPeak = false,
  });

  factory SalesDailyTrend.fromJson(Map<String, dynamic> json) {
    return SalesDailyTrend(
      dayName: (json['day_name'] as String?) ?? '',
      count: (json['count'] as num?)?.toInt() ?? 0,
      isPeak: (json['is_peak'] as bool?) ?? false,
    );
  }
}

class MenuSalesStat {
  final String menuName;
  final int portionsSold;
  final double totalRevenue;
  final String? imageUrl;

  MenuSalesStat({
    required this.menuName,
    required this.portionsSold,
    required this.totalRevenue,
    this.imageUrl,
  });

  factory MenuSalesStat.fromJson(Map<String, dynamic> json) {
    return MenuSalesStat(
      menuName: (json['menu_name'] as String?) ?? '',
      portionsSold: (json['portions_sold'] as num?)?.toInt() ?? 0,
      totalRevenue: (json['total_revenue'] as num?)?.toDouble() ?? 0.0,
      imageUrl: json['image_url'] as String?,
    );
  }
}

class SalesReportData {
  final SalesPeriod period;
  final String totalRevenueDisplay;
  final int totalPortions;
  final String peakSummary;
  final List<SalesDailyTrend> dailyTrends;
  final List<MenuSalesStat> menuSales;

  SalesReportData({
    required this.period,
    required this.totalRevenueDisplay,
    required this.totalPortions,
    required this.peakSummary,
    required this.dailyTrends,
    required this.menuSales,
  });

  factory SalesReportData.fromJson(
    Map<String, dynamic> json,
    SalesPeriod fallbackPeriod,
  ) {
    final rawTrends = (json['daily_trends'] as List<dynamic>?) ?? const [];
    final rawMenuSales = (json['menu_sales'] as List<dynamic>?) ?? const [];

    return SalesReportData(
      period: fallbackPeriod,
      totalRevenueDisplay: (json['total_revenue_display'] as String?) ?? 'Rp 0',
      totalPortions: (json['total_portions'] as num?)?.toInt() ?? 0,
      peakSummary: (json['peak_summary'] as String?) ?? '',
      dailyTrends: rawTrends
          .whereType<Map<String, dynamic>>()
          .map(SalesDailyTrend.fromJson)
          .toList(),
      menuSales: rawMenuSales
          .whereType<Map<String, dynamic>>()
          .map(MenuSalesStat.fromJson)
          .toList(),
    );
  }
}
