import 'package:flutter/material.dart';

import '../../../shared/theme/app_theme.dart';
import '../../../shared/utils/app_responsive.dart';
import '../../../shared/utils/menu_image_helper.dart';
import '../../models/category_model.dart';
import '../../models/menu_model.dart';
import '../../providers/operator_provider.dart';
import '../../widgets/operator_bottom_nav.dart';
import '../../widgets/operator_header.dart';
import '../category/add_category_screen.dart';
import 'add_menu_screen.dart';
import 'edit_menu_screen.dart';

class MenuListScreen extends StatefulWidget {
  final ValueChanged<int>? onNavigateTab;
  final bool initialSpeedDialOpen;

  const MenuListScreen({
    super.key,
    this.onNavigateTab,
    this.initialSpeedDialOpen = false,
  });

  @override
  State<MenuListScreen> createState() => _MenuListScreenState();
}

class _MenuListScreenState extends State<MenuListScreen>
    with SingleTickerProviderStateMixin {
  final OperatorProvider _service = OperatorProvider();
  int _selectedCategoryId = 0;

  bool _isSpeedDialOpen = false;
  late AnimationController _speedDialController;
  late Animation<double> _speedDialAnimation;

  @override
  void initState() {
    super.initState();
    _isSpeedDialOpen = widget.initialSpeedDialOpen;

    double initialAnimationValue = 0.0;
    if (widget.initialSpeedDialOpen) {
      initialAnimationValue = 1.0;
    }

    _speedDialController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
      value: initialAnimationValue,
    );
    _speedDialAnimation = CurvedAnimation(
      parent: _speedDialController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _service.addListener(_onServiceUpdate);
    _service.loadFromApi();
    MenuImageHelper.ensureInitialized().then((value) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _speedDialController.dispose();
    _service.removeListener(_onServiceUpdate);
    super.dispose();
  }

  void _onServiceUpdate() {
    if (mounted) {
      setState(() {});
    }
  }

  void _toggleSpeedDial() {
    setState(() {
      _isSpeedDialOpen = !_isSpeedDialOpen;
      if (_isSpeedDialOpen) {
        _speedDialController.forward();
      } else {
        _speedDialController.reverse();
      }
    });
  }

  void _closeSpeedDial() {
    if (_isSpeedDialOpen) {
      setState(() {
        _isSpeedDialOpen = false;
        _speedDialController.reverse();
      });
    }
  }

  void _handleDeleteMenu(MenuModel menu) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppTheme.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'Hapus Menu',
            style: AppTheme.display(
              size: 18,
              weight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
          content: Text(
            'Apakah Anda yakin ingin menghapus "${menu.name}" dari mesin vending?',
            style: AppTheme.sans(
              size: 14,
              color: AppTheme.textSecondary,
              height: 1.45,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: Text(
                'Batal',
                style: AppTheme.sans(
                  size: 14,
                  weight: FontWeight.w500,
                  color: AppTheme.textSecondary,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.danger,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () async {
                Navigator.pop(dialogContext);
                final error = await _service.deleteMenuRemote(menu.menuId);
                if (!mounted) {
                  return;
                }
                String snackMessage = 'Menu "${menu.name}" berhasil dihapus';
                if (error != null) {
                  snackMessage = error;
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(snackMessage),
                    backgroundColor: AppTheme.danger,
                  ),
                );
              },
              child: Text(
                'Hapus',
                style: AppTheme.sans(
                  size: 14,
                  weight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  List<MenuModel> _filterMenusByCategory(List<MenuModel> allMenus) {
    if (_selectedCategoryId == 0) {
      return allMenus;
    }

    final result = <MenuModel>[];
    for (final item in allMenus) {
      if (item.categoryId == _selectedCategoryId) {
        result.add(item);
      }
    }
    return result;
  }

  int _countMenusInCategory(List<MenuModel> allMenus, int categoryId) {
    int count = 0;
    for (final item in allMenus) {
      if (item.categoryId == categoryId) {
        count = count + 1;
      }
    }
    return count;
  }

  Widget _buildMenuListContent({
    required List<MenuModel> filteredMenus,
    required bool useTwoColumns,
    required double horizontalPadding,
  }) {
    if (filteredMenus.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: 320,
            child: _buildEmptyState(),
          ),
        ],
      );
    }

    if (useTwoColumns) {
      return GridView.builder(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          4,
          horizontalPadding,
          88,
        ),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          mainAxisExtent: 164,
        ),
        itemCount: filteredMenus.length,
        itemBuilder: (context, index) {
          return _buildMenuCard(filteredMenus[index]);
        },
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        4,
        horizontalPadding,
        88,
      ),
      itemCount: filteredMenus.length,
      separatorBuilder: (context, index) {
        return const SizedBox(height: 12);
      },
      itemBuilder: (context, index) {
        return _buildMenuCard(filteredMenus[index]);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final categories = _service.categories;
    final allMenus = _service.menus;
    final filteredMenus = _filterMenusByCategory(allMenus);

    return Scaffold(
      backgroundColor: AppTheme.background,
      floatingActionButton: _buildSpeedDial(context),
      body: Stack(
        children: [
          SafeArea(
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
                      final useTwoColumns = constraints.maxWidth >= 700;

                      return Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: AppResponsive.maxContentWidth,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 16),
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: hPad),
                                child: const OperatorHeader(
                                  title: 'Daftar Menu Tersedia',
                                  showBackButton: false,
                                ),
                              ),
                              const SizedBox(height: 16),
                              _buildCategoryChips(categories, allMenus, hPad),
                              const SizedBox(height: 12),
                              Expanded(
                                child: RefreshIndicator(
                                  onRefresh: _service.refreshFromServer,
                                  color: AppTheme.accent,
                                  backgroundColor: AppTheme.card,
                                  child: _buildMenuListContent(
                                    filteredMenus: filteredMenus,
                                    useTwoColumns: useTwoColumns,
                                    horizontalPadding: hPad,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                OperatorBottomNav(
                  currentIndex: 1,
                  onTap: (index) {
                    _closeSpeedDial();
                    if (widget.onNavigateTab != null) {
                      widget.onNavigateTab!(index);
                    }
                  },
                ),
              ],
            ),
          ),
          if (_isSpeedDialOpen)
            Positioned.fill(
              child: GestureDetector(
                key: const Key('speed_dial_barrier'),
                behavior: HitTestBehavior.opaque,
                onTap: _closeSpeedDial,
                child: Container(
                  color: const Color(0x3D1F1B16),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCategoryChips(
    List<CategoryModel> categories,
    List<MenuModel> allMenus,
    double hPad,
  ) {
    final totalCount = allMenus.length;

    return SizedBox(
      height: 38,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: hPad),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildCategoryChipItem(
              categoryId: 0,
              title: 'Semua ($totalCount)',
              isSelected: _selectedCategoryId == 0,
            ),
            for (final cat in categories) ...[
              const SizedBox(width: 8),
              _buildCategoryChipItem(
                categoryId: cat.categoryId,
                title:
                    '${cat.name} (${_countMenusInCategory(allMenus, cat.categoryId)})',
                isSelected: _selectedCategoryId == cat.categoryId,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryChipItem({
    required int categoryId,
    required String title,
    required bool isSelected,
  }) {
    Color bgColor = AppTheme.card;
    Color borderColor = AppTheme.hairlineStrong;
    Color textColor = AppTheme.textSecondary;
    FontWeight fontWeight = FontWeight.w500;

    if (isSelected) {
      bgColor = AppTheme.textPrimary;
      borderColor = AppTheme.textPrimary;
      textColor = Colors.white;
      fontWeight = FontWeight.w600;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          _closeSpeedDial();
          setState(() {
            _selectedCategoryId = categoryId;
          });
        },
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: borderColor),
          ),
          alignment: Alignment.center,
          child: Text(
            title,
            maxLines: 1,
            softWrap: false,
            style: AppTheme.sans(
              size: 13,
              weight: fontWeight,
              color: textColor,
              tabular: true,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMenuCard(MenuModel menu) {
    Color dotColor = AppTheme.positive;
    if (menu.stock <= 0) {
      dotColor = AppTheme.danger;
    } else if (menu.stock <= menu.minStock) {
      dotColor = AppTheme.accent;
    }

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.hairline),
        boxShadow: AppTheme.cardShadow,
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  menu.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.display(
                    size: 16,
                    weight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  menu.formattedPrice,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.display(
                    size: 14,
                    weight: FontWeight.w600,
                    color: AppTheme.accent,
                    tabular: true,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: dotColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Sisa ${menu.stock} porsi • Slot maks ${menu.slotCapacity}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.sans(
                          size: 12,
                          weight: FontWeight.w500,
                          color: AppTheme.textSecondary,
                          tabular: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        key: Key('menu_edit_${menu.menuId}'),
                        onTap: () {
                          _closeSpeedDial();
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (routeContext) {
                                return EditMenuScreen(
                                  menuId: menu.menuId,
                                  onBack: () {
                                    Navigator.pop(routeContext);
                                  },
                                  onNavigateTab: widget.onNavigateTab,
                                );
                              },
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceSubtle,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppTheme.hairlineStrong),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.edit_outlined,
                                size: 14,
                                color: AppTheme.textPrimary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Edit',
                                style: AppTheme.sans(
                                  size: 12,
                                  weight: FontWeight.w600,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        key: Key('menu_delete_${menu.menuId}'),
                        onTap: () {
                          _closeSpeedDial();
                          _handleDeleteMenu(menu);
                        },
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.dangerSoft,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppTheme.dangerHairline),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.delete_outline_rounded,
                                size: 14,
                                color: AppTheme.danger,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Hapus',
                                style: AppTheme.sans(
                                  size: 12,
                                  weight: FontWeight.w600,
                                  color: AppTheme.danger,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppTheme.surfaceSubtle,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.hairline),
            ),
            clipBehavior: Clip.antiAlias,
            child: _buildThumbnailImage(menu),
          ),
        ],
      ),
    );
  }

  Widget _buildThumbnailFallback() {
    return const Center(
      child: Icon(
        Icons.restaurant_outlined,
        size: 24,
        color: AppTheme.textMuted,
      ),
    );
  }

  Widget _buildThumbnailImage(MenuModel menu) {
    final assetPath = MenuImageHelper.resolveExistingAssetPath(menu);
    if (assetPath != null && assetPath.isNotEmpty) {
      return Image.asset(
        assetPath,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return _buildThumbnailFallback();
        },
      );
    }

    String rawUrl = '';
    if (menu.imageUrl != null) {
      rawUrl = menu.imageUrl!.trim();
    }
    if (rawUrl.startsWith('http://') || rawUrl.startsWith('https://')) {
      return Image.network(
        rawUrl,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return _buildThumbnailFallback();
        },
      );
    }

    return _buildThumbnailFallback();
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.restaurant_menu_outlined,
            size: 40,
            color: AppTheme.textMuted,
          ),
          const SizedBox(height: 12),
          Text(
            'Tidak ada menu pada kategori ini.',
            style: AppTheme.sans(
              size: 14,
              weight: FontWeight.w500,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpeedDial(BuildContext context) {
    double fabRotationTurns = 0.0;
    if (_isSpeedDialOpen) {
      fabRotationTurns = 0.125;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 70.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (_isSpeedDialOpen) ...[
            FadeTransition(
              opacity: _speedDialAnimation,
              child: ScaleTransition(
                scale: _speedDialAnimation,
                alignment: Alignment.bottomRight,
                child: _buildSpeedDialItem(
                  key: const Key('speed_dial_add_category'),
                  buttonColor: AppTheme.textPrimary,
                  icon: Icons.grid_view_rounded,
                  label: 'Tambah Kategori',
                  onTap: () {
                    _closeSpeedDial();
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (routeContext) {
                          return AddCategoryScreen(
                            onBack: () {
                              Navigator.pop(routeContext);
                            },
                            onNavigateTab: widget.onNavigateTab,
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),
            FadeTransition(
              opacity: _speedDialAnimation,
              child: ScaleTransition(
                scale: _speedDialAnimation,
                alignment: Alignment.bottomRight,
                child: _buildSpeedDialItem(
                  key: const Key('speed_dial_add_menu'),
                  buttonColor: AppTheme.accent,
                  icon: Icons.restaurant_rounded,
                  label: 'Tambah Menu',
                  onTap: () {
                    _closeSpeedDial();
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (routeContext) {
                          return AddMenuScreen(
                            onBack: () {
                              Navigator.pop(routeContext);
                            },
                            onNavigateTab: widget.onNavigateTab,
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          FloatingActionButton(
            key: const Key('stock_fab_add'),
            onPressed: _toggleSpeedDial,
            backgroundColor: AppTheme.accent,
            elevation: 3,
            shape: const CircleBorder(),
            child: AnimatedRotation(
              turns: fabRotationTurns,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              child: const Icon(
                Icons.add_rounded,
                color: Colors.white,
                size: 28,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpeedDialItem({
    required Key key,
    required Color buttonColor,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      key: key,
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.card,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.hairlineStrong),
              boxShadow: AppTheme.floatingShadow,
            ),
            child: Text(
              label,
              style: AppTheme.sans(
                size: 13,
                weight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: buttonColor,
              shape: BoxShape.circle,
              boxShadow: AppTheme.floatingShadow,
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
        ],
      ),
    );
  }
}
