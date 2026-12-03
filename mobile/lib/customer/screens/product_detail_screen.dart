import 'package:flutter/material.dart';

import '../models/cart_item.dart';
import '../models/customer_variation.dart';
import '../models/product_item.dart';
import '../models/topping_item.dart';
import '../providers/cart_provider.dart';
import '../widgets/fly_to_cart_animation.dart';
import '../widgets/smart_heat_header.dart';

class ProductDetailScreen extends StatefulWidget {
  final ProductItem product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final GlobalKey _productImageKey = GlobalKey();

  int _quantity = 1;
  String _spiceLevel = 'Tidak pedas';
  CustomerVariationOption? _selectedRequiredOption;

  final Set<String> _selectedToppingIds = {};
  bool _isAddingToCart = false;

  static const _brandTerracotta = Color(0xFFAB2F00);
  static const _peachBackground = Color(0xFFFFE1D1);
  static const _pageBackground = Color(0xFFFAF8FF);
  static const _neutralControl = Color(0xFF313131);
  static const _fallbackSpiceLevels = ['Tidak pedas', 'Sedang', 'Pedas'];

  bool get _hasApiVariations => widget.product.variationGroups.isNotEmpty;

  CustomerVariationGroup? get _requiredGroup {
    for (final group in widget.product.variationGroups) {
      if (group.isRequired && group.options.isNotEmpty) {
        return group;
      }
    }
    return null;
  }

  List<ToppingItem> get _availableToppings {
    if (!_hasApiVariations) {
      return ToppingItem.defaultToppings;
    }

    final items = <ToppingItem>[];
    for (final group in widget.product.variationGroups) {
      if (!group.isRequired) {
        for (final opt in group.options) {
          items.add(
            ToppingItem(
              id: 'opt_${opt.id}',
              optionId: opt.id,
              name: opt.name,
              price: opt.extraPrice,
            ),
          );
        }
      }
    }
    return items;
  }

  int get _maxQuantity {
    final stock = widget.product.stock;
    if (stock == null) return 99;
    return stock > 0 ? stock : 0;
  }

  @override
  void initState() {
    super.initState();
    final req = _requiredGroup;
    if (req != null && req.options.isNotEmpty) {
      _selectedRequiredOption = req.options.first;
      _spiceLevel = req.options.first.name;
    }
  }

  List<ToppingItem> get _selectedToppings => _availableToppings
      .where((t) => _selectedToppingIds.contains(t.id))
      .toList();

  int get _spiceExtraPrice => _selectedRequiredOption?.extraPrice ?? 0;

  int get _toppingPricePerServing =>
      _selectedToppings.fold(0, (sum, t) => sum + t.price);

  int get _pricePerServing =>
      widget.product.price + _spiceExtraPrice + _toppingPricePerServing;

  int get _totalPrice => _pricePerServing * _quantity;

  String _formatRupiah(int amount) {
    final s = amount.toString();
    final buf = StringBuffer();
    int count = 0;
    for (int i = s.length - 1; i >= 0; i--) {
      buf.write(s[i]);
      count++;
      if (count % 3 == 0 && i != 0) buf.write('.');
    }
    return 'Rp ${buf.toString().split('').reversed.join('')}';
  }

  void _addToCart() {
    if (_isAddingToCart || widget.product.isOutOfStock) return;
    setState(() => _isAddingToCart = true);

    final optionIds = <int>[
      if (_selectedRequiredOption != null) _selectedRequiredOption!.id,
      ..._selectedToppings.map((t) => t.optionId).whereType<int>(),
    ];

    final item = CartItem(
      productId: widget.product.id,
      menuId: widget.product.menuId,
      productName: widget.product.name,
      productImagePath: widget.product.imagePath,
      basePrice: widget.product.price,
      spiceExtraPrice: _spiceExtraPrice,
      quantity: _quantity,
      spiceLevel: _spiceLevel,
      selectedToppings: _selectedToppings,
      variationOptionIds: optionIds,
      maxStock: widget.product.stock,
    );

    final cartNotifier = CartProvider.of(context, listen: false);

    final renderBox =
        _productImageKey.currentContext?.findRenderObject() as RenderBox?;
    final Rect startRect;
    if (renderBox != null && renderBox.hasSize && renderBox.attached) {
      final origin = renderBox.localToGlobal(Offset.zero);
      startRect = origin & renderBox.size;
    } else {
      final mediaQuery = MediaQuery.of(context);
      startRect = Rect.fromLTWH(0, 80, mediaQuery.size.width, 240);
    }

    final Offset targetCenter = cartNotifier.getCartIconCenter(context);

    FlyToCartAnimation.run(
      context: context,
      imagePath: widget.product.imagePath,
      startRect: startRect,
      targetCenter: targetCenter,
      onCompleted: () {
        cartNotifier.addItem(item);
        if (mounted) {
          Navigator.of(context).pop();
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final toppings = _availableToppings;

    return Scaffold(
      backgroundColor: _pageBackground,
      bottomNavigationBar: _buildBottomBar(),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            SmartHeatHeader(
              pageTitle: 'Detail Menu',
              showLogo: false,
              simpleBack: true,
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeroImage(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildProductInfo(),
                          const SizedBox(height: 24),
                          _buildQuantitySection(),
                          const SizedBox(height: 24),
                          _buildSpiceSection(),
                          if (toppings.isNotEmpty) ...[
                            const SizedBox(height: 24),
                            _buildToppingSection(toppings),
                          ],
                          const SizedBox(height: 120),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroImage() {
    final path = widget.product.imagePath;
    Widget fallback() => Container(
          color: const Color(0xFFFFECE5),
          child: const Center(
            child: Icon(
              Icons.fastfood_outlined,
              size: 64,
              color: _brandTerracotta,
            ),
          ),
        );

    final imageWidget =
        (path.startsWith('http://') || path.startsWith('https://'))
            ? Image.network(
                path,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback(),
              )
            : Image.asset(
                path,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback(),
              );

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
      child: ClipRRect(
        key: _productImageKey,
        borderRadius: BorderRadius.circular(8),
        child: AspectRatio(
          aspectRatio: 1.08,
          child: imageWidget,
        ),
      ),
    );
  }

  Widget _buildProductInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.product.name,
          style: const TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w400,
            color: Color(0xFF000000),
            height: 1.15,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              widget.product.formattedPrice,
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w900,
                color: Color(0xFF000000),
                letterSpacing: -0.5,
              ),
            ),
            if (widget.product.stock != null) ...[
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: widget.product.isOutOfStock
                      ? const Color(0xFFFEE2E2)
                      : const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  widget.product.isOutOfStock
                      ? 'Stok Habis'
                      : 'Stok: ${widget.product.stock}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: widget.product.isOutOfStock
                        ? const Color(0xFFB91C1C)
                        : const Color(0xFF15803D),
                  ),
                ),
              ),
            ],
          ],
        ),
        if (widget.product.description != null) ...[
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              color: _peachBackground,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              widget.product.description!,
              style: const TextStyle(
                fontSize: 15,
                color: Color(0xFF000000),
                height: 1.45,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildQuantitySection() {
    final canIncrement = _quantity < _maxQuantity;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Jumlah Porsi',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: Color(0xFF000000),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _QuantityButton(
              icon: Icons.remove,
              enabled: _quantity > 1,
              onTap: () {
                if (_quantity > 1) setState(() => _quantity--);
              },
            ),
            SizedBox(
              width: 48,
              child: Center(
                child: Text(
                  '$_quantity',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF000000),
                  ),
                ),
              ),
            ),
            _QuantityButton(
              icon: Icons.add,
              enabled: canIncrement,
              onTap: () {
                if (canIncrement) setState(() => _quantity++);
              },
            ),
            const SizedBox(width: 12),
            const Text(
              'porsi',
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF666666),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSpiceSection() {
    final reqGroup = _requiredGroup;

    if (reqGroup != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            reqGroup.name,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFF000000),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: reqGroup.options.map((opt) {
              final isActive = _selectedRequiredOption?.id == opt.id;
              final label = opt.extraPrice > 0
                  ? '${opt.name} (${opt.formattedExtraPrice})'
                  : opt.name;

              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedRequiredOption = opt;
                    _spiceLevel = opt.name;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: isActive ? _neutralControl : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _neutralControl, width: 1.5),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                      color: isActive ? Colors.white : _neutralControl,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tingkat Kepedasan',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: Color(0xFF000000),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: _fallbackSpiceLevels.map((level) {
            final isActive = _spiceLevel == level;
            return Padding(
              padding: const EdgeInsets.only(right: 10),
              child: GestureDetector(
                onTap: () => setState(() => _spiceLevel = level),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: isActive ? _neutralControl : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _neutralControl, width: 1.5),
                  ),
                  child: Text(
                    level,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                      color: isActive ? Colors.white : _neutralControl,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildToppingSection(List<ToppingItem> toppings) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Pilihan Topping',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: Color(0xFF000000),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Dapat memilih lebih dari satu',
          style: TextStyle(
            fontSize: 12,
            color: Color(0xFF666666),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 10),
        ...toppings.map((topping) {
          final isSelected = _selectedToppingIds.contains(topping.id);
          return InkWell(
            onTap: () {
              setState(() {
                if (isSelected) {
                  _selectedToppingIds.remove(topping.id);
                } else {
                  _selectedToppingIds.add(topping.id);
                }
              });
            },
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              child: Row(
                children: [
                  Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: isSelected ? _brandTerracotta : Colors.white,
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(
                        color: isSelected
                            ? _brandTerracotta
                            : const Color(0xFFB0ADB8),
                        width: 1.5,
                      ),
                    ),
                    child: isSelected
                        ? const Icon(Icons.check, color: Colors.white, size: 14)
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      topping.name,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: const Color(0xFF1A1A1A),
                      ),
                    ),
                  ),
                  Text(
                    topping.formattedPrice,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w600,
                      color: isSelected
                          ? _brandTerracotta
                          : const Color(0xFF666666),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildBottomBar() {
    final disabled = _isAddingToCart || widget.product.isOutOfStock;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 16),
          child: SizedBox(
            height: 60,
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _brandTerracotta,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: disabled ? null : _addToCart,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    widget.product.isOutOfStock
                        ? 'Stok Habis'
                        : 'Tambah pesanan',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                    ),
                  ),
                  if (!widget.product.isOutOfStock) ...[
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 12),
                      width: 1.5,
                      height: 18,
                      color: Colors.white.withValues(alpha: 0.45),
                    ),
                    Text(
                      _formatRupiah(_totalPrice),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuantityButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _QuantityButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: enabled ? Colors.white : const Color(0xFFF5F4F8),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: enabled ? const Color(0xFF313131) : const Color(0xFFD6D3DC),
            width: 1.2,
          ),
        ),
        child: Center(
          child: Icon(
            icon,
            size: 20,
            color: enabled ? const Color(0xFF1A1A1A) : const Color(0xFFB0ADB8),
          ),
        ),
      ),
    );
  }
}
