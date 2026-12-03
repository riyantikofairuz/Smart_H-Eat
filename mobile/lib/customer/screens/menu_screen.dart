import 'package:flutter/material.dart';

import '../data/dummy_data.dart';
import '../models/banner_item.dart';
import '../models/product_item.dart';
import '../services/kiosk_api_service.dart';
import '../widgets/banner_carousel.dart';
import '../widgets/category_filter.dart';
import '../widgets/product_card.dart';
import '../widgets/smart_heat_header.dart';
import 'cart_screen.dart';
import 'product_detail_screen.dart';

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

  Future<void> _handleCartTap() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const CartScreen()),
    );
    if (mounted) {
      _syncWithBackend();
    }
  }

  Future<void> _handleProductSelect(ProductItem product) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ProductDetailScreen(product: product),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayedProducts = _filteredProducts;

    return Scaffold(
      backgroundColor: const Color(0xFFFAF8FF),
      body: SafeArea(
        child: Column(
          children: [
            SmartHeatHeader(onCartTap: _handleCartTap),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _syncWithBackend,
                color: const Color(0xFFAB2F00),
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 14, bottom: 14),
                        child: BannerCarousel(banners: _banners),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 14),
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
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        sliver: SliverGrid(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            childAspectRatio: 1.05,
                            crossAxisSpacing: 26,
                            mainAxisSpacing: 18,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final product = displayedProducts[index];
                              return ProductCard(
                                product: product,
                                onSelect: () => _handleProductSelect(product),
                              );
                            },
                            childCount: displayedProducts.length,
                          ),
                        ),
                      )
                    else
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 40),
                          child: Center(
                            child: Text(
                              'Tidak ada produk untuk kategori ini.',
                              style:
                                  TextStyle(fontSize: 14, color: Colors.grey),
                            ),
                          ),
                        ),
                      ),
                    const SliverToBoxAdapter(child: SizedBox(height: 24)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
