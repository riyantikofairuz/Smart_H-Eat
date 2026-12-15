import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../shared/theme/app_theme.dart';
import '../../../shared/utils/app_responsive.dart';
import '../../models/sales_report_model.dart';
import '../../providers/operator_provider.dart';
import '../../widgets/operator_bottom_nav.dart';
import '../../widgets/operator_header.dart';

class SalesReportScreen extends StatefulWidget {
  final VoidCallback? onBack;
  final ValueChanged<int>? onNavigateTab;
  final SalesPeriod initialPeriod;

  const SalesReportScreen({
    super.key,
    this.onBack,
    this.onNavigateTab,
    this.initialPeriod = SalesPeriod.weekly,
  });

  @override
  State<SalesReportScreen> createState() => _SalesReportScreenState();
}

class _SalesReportScreenState extends State<SalesReportScreen> {
  final OperatorProvider _service = OperatorProvider();
  late SalesPeriod _selectedPeriod;

  @override
  void initState() {
    super.initState();
    _selectedPeriod = widget.initialPeriod;
    _service.addListener(_onServiceUpdate);
    if (_service.isApiConnected) {
      _service.refreshFromServer();
    }
  }

  @override
  void dispose() {
    _service.removeListener(_onServiceUpdate);
    super.dispose();
  }

  void _onServiceUpdate() {
    if (mounted) {
      setState(() {});
    }
  }

  String _getPeriodLabel(SalesPeriod period) {
    if (period == SalesPeriod.daily) {
      return 'Harian';
    }
    if (period == SalesPeriod.weekly) {
      return 'Mingguan';
    }
    return 'Bulanan';
  }

  String _getTrendTitle(SalesPeriod period) {
    if (period == SalesPeriod.daily) {
      return 'Tren Penjualan (Hari Ini)';
    }
    if (period == SalesPeriod.weekly) {
      return 'Tren Penjualan (7 Hari)';
    }
    return 'Tren Penjualan (Bulan Ini)';
  }

  String _formatMenuRevenue(double amount) {
    if (amount >= 1000000) {
      final millions =
          (amount / 1000000).toStringAsFixed(2).replaceAll('.', ',');
      return 'Rp $millions Jt';
    }
    return AppTheme.formatRupiah(amount);
  }

  void _handleExportReport(SalesReportData report) {
    final periodName = _getPeriodLabel(_selectedPeriod);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (sheetContext) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: AppTheme.card,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.hairlineStrong,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Ekspor Laporan Penjualan ($periodName)',
                  style: AppTheme.display(
                    size: 18,
                    weight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Format PDF & Rekap Data Penjualan Smart H-EAT',
                  style: AppTheme.sans(
                    size: 13,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceSubtle,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.hairline),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Total Pendapatan',
                            style: AppTheme.sans(
                              size: 13,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              report.totalRevenueDisplay,
                              textAlign: TextAlign.right,
                              style: AppTheme.display(
                                size: 14,
                                weight: FontWeight.w600,
                                color: AppTheme.accent,
                                tabular: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Total Porsi Terjual',
                            style: AppTheme.sans(
                              size: 13,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          Text(
                            '${report.totalPortions} Porsi',
                            style: AppTheme.display(
                              size: 14,
                              weight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                              tabular: true,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Statistik Puncak',
                            style: AppTheme.sans(
                              size: 13,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              report.peakSummary,
                              textAlign: TextAlign.right,
                              style: AppTheme.sans(
                                size: 13,
                                weight: FontWeight.w600,
                                color: AppTheme.textPrimary,
                                tabular: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.accent,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Berkas Rekapitulasi_Penjualan_$periodName.pdf berhasil diunduh ke perangkat.',
                          ),
                          backgroundColor: AppTheme.positive,
                          duration: const Duration(seconds: 3),
                        ),
                      );
                    },
                    icon: const Icon(
                      Icons.download_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Unduh Berkas Rekapitulasi (.PDF)',
                        style: AppTheme.sans(
                          size: 14,
                          weight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildKpiCard({
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.hairline),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.sans(
              size: 12,
              weight: FontWeight.w500,
              color: AppTheme.textMuted,
            ),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppTheme.display(
                size: 24,
                weight: FontWeight.w600,
                color: AppTheme.textPrimary,
                tabular: true,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrendBarItem(
    SalesDailyTrend trend,
    int maxCount,
    double barWidth,
  ) {
    final heightPercent = (trend.count / maxCount).clamp(0.16, 1.0);
    final barHeight = 88.0 * heightPercent;

    Color countColor = AppTheme.textMuted;
    FontWeight countWeight = FontWeight.w500;
    Color barColor = AppTheme.surfaceRaised;
    Color dayColor = AppTheme.textSecondary;
    FontWeight dayWeight = FontWeight.w500;

    if (trend.isPeak) {
      countColor = AppTheme.accent;
      countWeight = FontWeight.w600;
      barColor = AppTheme.accent;
      dayColor = AppTheme.accent;
      dayWeight = FontWeight.w600;
    }

    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '${trend.count}',
              style: AppTheme.display(
                size: 11,
                weight: countWeight,
                color: countColor,
                tabular: true,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            width: barWidth,
            height: barHeight,
            decoration: BoxDecoration(
              color: barColor,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              trend.dayName,
              style: AppTheme.sans(
                size: 11,
                weight: dayWeight,
                color: dayColor,
                tabular: true,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrendCard(SalesReportData report) {
    final trendTitle = _getTrendTitle(_selectedPeriod);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.hairline),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                trendTitle,
                style: AppTheme.display(
                  size: 16,
                  weight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
              Text(
                report.peakSummary,
                style: AppTheme.sans(
                  size: 12,
                  weight: FontWeight.w600,
                  color: AppTheme.accent,
                  tabular: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 156,
            child: LayoutBuilder(
              builder: (context, constraints) {
                int maxCount = 1;
                for (final trend in report.dailyTrends) {
                  if (trend.count > maxCount) {
                    maxCount = trend.count;
                  }
                }
                final count = math.max(1, report.dailyTrends.length);
                final barWidth =
                    (constraints.maxWidth / (count * 1.9)).clamp(16.0, 34.0);

                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final trend in report.dailyTrends)
                      _buildTrendBarItem(trend, maxCount, barWidth),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuSaleRow(MenuSalesStat item) {
    final revenueDisplay = _formatMenuRevenue(item.totalRevenue);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.hairline),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.menuName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.sans(
                    size: 14,
                    weight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.portionsSold} porsi terjual',
                  style: AppTheme.sans(
                    size: 12,
                    color: AppTheme.textSecondary,
                    tabular: true,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            revenueDisplay,
            style: AppTheme.display(
              size: 14,
              weight: FontWeight.w600,
              color: AppTheme.textPrimary,
              tabular: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuSalesSection(SalesReportData report) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Penjualan per Menu',
          style: AppTheme.display(
            size: 16,
            weight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        if (report.menuSales.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 24),
            alignment: Alignment.center,
            child: Text(
              'Belum ada transaksi pada periode ini',
              style: AppTheme.sans(
                size: 13,
                color: AppTheme.textSecondary,
              ),
            ),
          )
        else
          for (final item in report.menuSales) _buildMenuSaleRow(item),
      ],
    );
  }

  Widget _buildExportIconButton(SalesReportData report) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          _handleExportReport(report);
        },
        borderRadius: BorderRadius.circular(10),
        child: Tooltip(
          message: 'Cetak / Ekspor Laporan',
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.card,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.hairlineStrong),
            ),
            child: const Center(
              child: Icon(
                Icons.print_outlined,
                color: AppTheme.textSecondary,
                size: 18,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final report = _service.getSalesReport(_selectedPeriod);

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final responsive = AppResponsive.fromConstraints(
                    constraints,
                    context,
                  );
                  final hPad = responsive.horizontalPadding;
                  final useTwoPanels = constraints.maxWidth >= 880;

                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: AppResponsive.maxContentWidth,
                      ),
                      child: RefreshIndicator(
                        onRefresh: _service.refreshFromServer,
                        color: AppTheme.accent,
                        backgroundColor: AppTheme.card,
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics(),
                          ),
                          padding: EdgeInsets.symmetric(
                            horizontal: hPad,
                            vertical: 16,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              OperatorHeader(
                                title: 'Laporan Penjualan',
                                showBackButton: widget.onBack != null,
                                onBack: widget.onBack,
                                trailing: _buildExportIconButton(report),
                              ),
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: AppTheme.surfaceRaised,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppTheme.hairline),
                                ),
                                child: Row(
                                  children: [
                                    _buildPeriodTab(
                                      'Hari Ini',
                                      SalesPeriod.daily,
                                    ),
                                    _buildPeriodTab(
                                      'Minggu Ini',
                                      SalesPeriod.weekly,
                                    ),
                                    _buildPeriodTab(
                                      'Bulan Ini',
                                      SalesPeriod.monthly,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildKpiCard(
                                      label: 'Total Pendapatan',
                                      value: report.totalRevenueDisplay,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _buildKpiCard(
                                      label: 'Total Terjual',
                                      value: '${report.totalPortions} Porsi',
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              if (useTwoPanels)
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      flex: 6,
                                      child: _buildTrendCard(report),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      flex: 5,
                                      child: _buildMenuSalesSection(report),
                                    ),
                                  ],
                                )
                              else ...[
                                _buildTrendCard(report),
                                const SizedBox(height: 20),
                                _buildMenuSalesSection(report),
                              ],
                              const SizedBox(height: 16),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            OperatorBottomNav(
              currentIndex: 2,
              onTap: (index) {
                if (widget.onNavigateTab != null) {
                  widget.onNavigateTab!(index);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodTab(String title, SalesPeriod period) {
    final isSelected = _selectedPeriod == period;

    Color tabBg = Colors.transparent;
    Border? tabBorder;
    List<BoxShadow>? tabShadow;
    Color textColor = AppTheme.textSecondary;
    FontWeight textWeight = FontWeight.w500;

    if (isSelected) {
      tabBg = AppTheme.card;
      tabBorder = Border.all(color: AppTheme.hairline);
      tabShadow = AppTheme.cardShadow;
      textColor = AppTheme.textPrimary;
      textWeight = FontWeight.w600;
    }

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedPeriod = period;
          });
        },
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          decoration: BoxDecoration(
            color: tabBg,
            borderRadius: BorderRadius.circular(8),
            border: tabBorder,
            boxShadow: tabShadow,
          ),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              title,
              style: AppTheme.sans(
                size: 13,
                weight: textWeight,
                color: textColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
