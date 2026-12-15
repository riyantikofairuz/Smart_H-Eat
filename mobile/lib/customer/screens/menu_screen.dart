import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../shared/utils/app_responsive.dart';
import '../../shared/theme/app_theme.dart';
import '../data/dummy_data.dart';
import '../models/banner_model.dart';
import '../models/product_model.dart';
import '../services/kiosk_api_service.dart';
import '../widgets/banner_carousel.dart';
import '../widgets/category_filter.dart';
import '../widgets/product_card.dart';
import '../widgets/product_detail_sheet.dart';
import '../widgets/smart_heat_header.dart';
import 'payment_screen.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  String _selectedCategory = 'Semua';
  List<String> _categories = DummyData.categories;
  List<ProductItem> _products = DummyData.products;
  List<BannerItem> _banners = DummyData.banners;

  @override
  void initState() {
    super.initState();
    _syncWithBackend();
  }

  Future<void> _syncWithBackend() async {
    final api = KioskApiService.instance;
    final results = await Future.wait([
      api.fetchCatalog(),
      api.fetchPromotions(),
    ]);

    if (!mounted) return;

    final catalog = results[0] as KioskCatalogResult?;
    final promos = results[1] as KioskPromotionsResult?;

    if (catalog == null && promos == null) return;

    setState(() {
      if (catalog != null && catalog.products.isNotEmpty) {
        _categories = catalog.categories;
        _products = catalog.products;
        if (!_categories.contains(_selectedCategory)) {
          _selectedCategory = 'Semua';
        }
      }
      if (promos != null && promos.banners.isNotEmpty) {
        _banners = promos.banners;
      }
    });
  }

  List<ProductItem> get _filteredProducts {
    if (_selectedCategory == 'Semua') {
      return _products;
    }
    return _products
        .where((product) => product.category == _selectedCategory)
        .toList();
  }

  Future<void> _handleProductSelect(ProductItem product) async {
    final outcome = await ProductDetailSheet.show(context, product: product);

    if (!mounted || outcome == null) return;

    if (outcome.isLiveSession) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => PaymentPage(orderSession: outcome.orderSession),
        ),
      );
    } else {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => PaymentPage(initialTotal: outcome.offlineTotal),
        ),
      );
    }

    if (mounted) {
      _syncWithBackend();
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayedProducts = _filteredProducts;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    return Scaffold(
      backgroundColor: CustomerTheme.background,
      body: SafeArea(
        child: Column(
          children: [
            const SmartHeatHeader(),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final effectiveWidth = math.min(
                    constraints.maxWidth,
                    AppResponsive.maxContentWidth,
                  );
                  final responsive = AppResponsive(
                    width: effectiveWidth,
                    height: constraints.maxHeight,
                  );
                  final hPad = responsive.horizontalPadding;
                  final gridWidth = math.max(
                    200.0,
                    effectiveWidth - (hPad * 2),
                  );
                  final sectionGap = responsive.isCompact ? 16.0 : 20.0;

                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: AppResponsive.maxContentWidth,
                      ),
                      child: RefreshIndicator(
                        onRefresh: _syncWithBackend,
                        color: CustomerTheme.accent,
                        backgroundColor: CustomerTheme.card,
                        child: CustomScrollView(
                          physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics(),
                          ),
                          slivers: [
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsets.only(
                                  top: sectionGap,
                                  bottom: sectionGap,
                                ),
                                child: BannerCarousel(banners: _banners),
                              ),
                            ),
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsets.only(bottom: sectionGap),
                                child: CategoryFilter(
                                  categories: _categories,
                                  selectedCategory: _selectedCategory,
                                  onCategorySelected: (category) {
                                    setState(() {
                                      _selectedCategory = category;
                                    });
                                  },
                                ),
                              ),
                            ),
                            if (displayedProducts.isNotEmpty)
                              SliverPadding(
                                padding: EdgeInsets.symmetric(horizontal: hPad),
                                sliver: SliverGrid(
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: responsive.gridColumns,
                                        crossAxisSpacing:
                                            responsive.gridCrossSpacing,
                                        mainAxisSpacing:
                                            responsive.gridMainSpacing,
                                        mainAxisExtent:
                                            ProductCard.calculateMainAxisExtent(
                                              responsive,
                                              gridWidth,
                                              textScale: textScale,
                                            ),
                                      ),
                                  delegate: SliverChildBuilderDelegate((
                                    context,
                                    index,
                                  ) {
                                    final product = displayedProducts[index];
                                    return ProductCard(
                                      product: product,
                                      onSelect: () =>
                                          _handleProductSelect(product),
                                    );
                                  }, childCount: displayedProducts.length),
                                ),
                              )
                            else
                              SliverToBoxAdapter(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 48,
                                    horizontal: 24,
                                  ),
                                  child: Center(
                                    child: Text(
                                      'Tidak ada hidangan pada kategori ini',
                                      textAlign: TextAlign.center,
                                      style: CustomerTheme.sans(
                                        size: 14,
                                        weight: FontWeight.w500,
                                        color: CustomerTheme.textMuted,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            const SliverToBoxAdapter(
                              child: SizedBox(height: 24),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
