import 'package:flutter/material.dart';

import '../../../shared/theme/app_theme.dart';
import '../../../shared/utils/app_responsive.dart';
import '../../models/sales_report_model.dart';
import '../../providers/operator_provider.dart';
import '../../widgets/operator_bottom_nav.dart';
import '../../widgets/operator_header.dart';

class OperatorDashboardScreen extends StatefulWidget {
  final ValueChanged<int>? onNavigateTab;

  const OperatorDashboardScreen({super.key, this.onNavigateTab});

  @override
  State<OperatorDashboardScreen> createState() =>
      _OperatorDashboardScreenState();
}

class _OperatorDashboardScreenState extends State<OperatorDashboardScreen> {
  final OperatorProvider _service = OperatorProvider();

  @override
  void initState() {
    super.initState();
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

  Widget _buildMetricCard({required String label, required String value}) {
    return Container(
      width: double.infinity,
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
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.sans(
              size: 13,
              weight: FontWeight.w400,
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
                size: 26,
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

  Widget _buildStockStatusCard(int lowStockCount) {
    final hasLowStock = lowStockCount > 0;

    Color cardBg = AppTheme.card;
    Color borderColor = AppTheme.positive;
    Color dotColor = AppTheme.positive;
    String statusLabel = 'Stok aman';
    Color statusColor = AppTheme.positive;
    String countText = 'Semua slot terisi';
    String headline = 'Seluruh stok slot mesin mencukupi';
    String subtitle =
        'Ketuk kartu ini untuk meninjau daftar menu atau menyesuaikan kapasitas slot.';

    if (hasLowStock) {
      cardBg = AppTheme.accentSoft;
      borderColor = AppTheme.danger;
      dotColor = AppTheme.danger;
      statusLabel = 'Perlu isi ulang';
      statusColor = AppTheme.accent;
      countText = '$lowStockCount Slot Menipis';
      headline = 'Beberapa slot menu mulai menipis';
      subtitle = 'Periksa stok hidangan yang tersisa sedikit dan lakukan pengisian ulang sebelum habis.';
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          if (widget.onNavigateTab != null) {
            widget.onNavigateTab!(1);
          }
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 4,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: dotColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        statusLabel,
                        style: AppTheme.sans(
                          size: 13,
                          weight: FontWeight.w600,
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    countText,
                    style: AppTheme.display(
                      size: 13,
                      weight: FontWeight.w600,
                      color: statusColor,
                      tabular: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                headline,
                style: AppTheme.display(
                  size: 17,
                  weight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: AppTheme.sans(
                  size: 13,
                  color: AppTheme.textSecondary,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dailyReport = _service.getSalesReport(SalesPeriod.daily);
    final lowStockItems = <dynamic>[];
    for (final menu in _service.menus) {
      if (menu.stock <= menu.minStock) {
        lowStockItems.add(menu);
      }
    }

    int lowStockCount = 3;
    if (_service.isApiConnected) {
      lowStockCount = lowStockItems.length;
    } else if (lowStockItems.isNotEmpty) {
      lowStockCount = lowStockItems.length;
    }

    int displayedPortions = 70;
    if (_service.isApiConnected || dailyReport.totalPortions > 0) {
      displayedPortions = dailyReport.totalPortions;
    }

    String revenueDisplay = 'Rp 2,8 Jt';
    if (dailyReport.totalRevenueDisplay.isNotEmpty) {
      revenueDisplay = dailyReport.totalRevenueDisplay;
    }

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
                  final useThreeColumns = constraints.maxWidth >= 680;

                  final revenueCard = _buildMetricCard(
                    label: 'Total Pendapatan Hari ini',
                    value: revenueDisplay,
                  );
                  final portionCard = _buildMetricCard(
                    label: 'Porsi Terjual',
                    value: '$displayedPortions Porsi',
                  );
                  final tempCard = _buildMetricCard(
                    label: 'Suhu Vending',
                    value: '60°C',
                  );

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
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const OperatorHeader(),
                              const SizedBox(height: 20),
                              _buildStockStatusCard(lowStockCount),
                              const SizedBox(height: 24),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Flexible(
                                    child: Text(
                                      'Ringkasan operasional',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTheme.sans(
                                        size: 13,
                                        weight: FontWeight.w600,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Live Update',
                                    style: AppTheme.sans(
                                      size: 12,
                                      weight: FontWeight.w400,
                                      color: AppTheme.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              if (useThreeColumns)
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(child: revenueCard),
                                    const SizedBox(width: 16),
                                    Expanded(child: portionCard),
                                    const SizedBox(width: 16),
                                    Expanded(child: tempCard),
                                  ],
                                )
                              else ...[
                                revenueCard,
                                const SizedBox(height: 12),
                                portionCard,
                                const SizedBox(height: 12),
                                tempCard,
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
              currentIndex: 0,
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
}
