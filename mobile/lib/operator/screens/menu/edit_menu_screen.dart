import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../shared/theme/app_theme.dart';
import '../../../shared/utils/app_responsive.dart';
import '../../models/category_model.dart';
import '../../models/menu_model.dart';
import '../../providers/operator_provider.dart';
import '../../widgets/operator_bottom_nav.dart';
import '../../widgets/operator_header.dart';
import 'add_menu_screen.dart';

class EditMenuScreen extends StatefulWidget {
  final int? menuId;
  final VoidCallback? onBack;
  final ValueChanged<int>? onNavigateTab;

  const EditMenuScreen({
    super.key,
    this.menuId,
    this.onBack,
    this.onNavigateTab,
  });

  @override
  State<EditMenuScreen> createState() => _EditMenuScreenState();
}

class _EditMenuScreenState extends State<EditMenuScreen> {
  final OperatorProvider _service = OperatorProvider();
  late TextEditingController _nameController;
  late TextEditingController _priceController;

  late MenuModel _menu;
  late int _selectedCategoryId;
  late int _stockCount;
  String? _selectedImageNotice;

  @override
  void initState() {
    super.initState();

    MenuModel? found;
    if (widget.menuId != null) {
      found = _service.getMenuById(widget.menuId!);
    } else if (_service.menus.isNotEmpty) {
      found = _service.menus.first;
    }

    if (found != null) {
      _menu = found;
    } else if (_service.menus.isNotEmpty) {
      _menu = _service.menus.first;
    } else {
      _menu = const MenuModel(
        menuId: 1,
        categoryId: 1,
        name: 'Mie Tarempa Kering',
        price: 25000,
        imageUrl: 'assets/images/menu/mie-ayam.jpg',
        stock: 10,
        slotCapacity: 10,
      );
    }

    _nameController = TextEditingController(text: _menu.name);
    _priceController = TextEditingController(
      text: _menu.price.round().toString(),
    );
    _selectedCategoryId = _menu.categoryId;
    _stockCount = _menu.stock.clamp(0, 10);
    _selectedImageNotice = _menu.imageUrl;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  void _handlePickPhoto() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (sheetContext) {
        return Material(
          color: AppTheme.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          child: SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Perbarui Foto Menu',
                    style: AppTheme.display(
                      size: 18,
                      weight: FontWeight.w600,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.photo_library_outlined,
                      color: AppTheme.accent,
                    ),
                    title: Text(
                      'Pilih dari Galeri',
                      style: AppTheme.sans(
                        size: 14,
                        weight: FontWeight.w500,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      setState(() {
                        _selectedImageNotice = 'Foto menu diperbarui';
                      });
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Foto menu berhasil diperbarui.'),
                          backgroundColor: AppTheme.positive,
                        ),
                      );
                    },
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.camera_alt_outlined,
                      color: AppTheme.accent,
                    ),
                    title: Text(
                      'Ambil Foto Kamera Baru',
                      style: AppTheme.sans(
                        size: 14,
                        weight: FontWeight.w500,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      setState(() {
                        _selectedImageNotice = 'Foto kamera baru diperbarui';
                      });
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Foto kamera berhasil diambil.'),
                          backgroundColor: AppTheme.positive,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  bool _isDuplicateWithOtherMenu(String candidateName) {
    final normalized = candidateName.toLowerCase();
    for (final item in _service.menus) {
      if (item.menuId != _menu.menuId &&
          item.name.trim().toLowerCase() == normalized) {
        return true;
      }
    }
    return false;
  }

  Future<void> _handleSimpanMenu() async {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nama makanan / menu tidak boleh kosong!'),
          backgroundColor: AppTheme.danger,
        ),
      );
      return;
    }

    final rawPrice = _priceController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final parsedPrice = int.tryParse(rawPrice);
    if (parsedPrice == null || parsedPrice <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Harga makanan / menu tidak boleh kosong!'),
          backgroundColor: AppTheme.danger,
        ),
      );
      return;
    }

    if (_isDuplicateWithOtherMenu(name)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Menu "$name" sudah digunakan oleh menu lain!'),
          backgroundColor: AppTheme.danger,
        ),
      );
      return;
    }

    final updated = _menu.copyWith(
      name: name,
      price: parsedPrice,
      categoryId: _selectedCategoryId,
      stock: _stockCount.clamp(0, 10),
      slotCapacity: 10,
      imageUrl: _menu.imageUrl,
    );

    final error = await _service.updateMenuRemote(updated);
    if (!mounted) {
      return;
    }

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: AppTheme.danger,
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Menu "$name" berhasil diperbarui!'),
        backgroundColor: AppTheme.positive,
      ),
    );

    if (widget.onBack != null) {
      widget.onBack!();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _handleTabNavigation(int index) {
    Navigator.of(context).pop();
    if (widget.onNavigateTab != null) {
      widget.onNavigateTab!(index);
    }
  }

  Widget _buildCategoryChip(CategoryModel cat) {
    final isSelected = cat.categoryId == _selectedCategoryId;

    Color bgColor = AppTheme.surfaceSubtle;
    Color borderColor = AppTheme.hairlineStrong;
    Color textColor = AppTheme.textSecondary;
    FontWeight fontWeight = FontWeight.w500;

    if (isSelected) {
      bgColor = AppTheme.textPrimary;
      borderColor = AppTheme.textPrimary;
      textColor = Colors.white;
      fontWeight = FontWeight.w600;
    }

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedCategoryId = cat.categoryId;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: borderColor),
        ),
        child: Text(
          cat.name,
          style: AppTheme.sans(
            size: 13,
            weight: fontWeight,
            color: textColor,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categories = _service.categories;

    String uploadTitle = 'Unggah foto menu';
    Color uploadTitleColor = AppTheme.textPrimary;
    if (_selectedImageNotice != null && _selectedImageNotice!.isNotEmpty) {
      uploadTitle = _selectedImageNotice!;
      uploadTitleColor = AppTheme.accent;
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

                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: EdgeInsets.symmetric(
                          horizontal: hPad,
                          vertical: 16,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            OperatorHeader(
                              title: 'Edit Menu',
                              onBack: widget.onBack,
                            ),
                            const SizedBox(height: 20),
                            Container(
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
                                    'Foto Makanan',
                                    style: AppTheme.sans(
                                      size: 13,
                                      weight: FontWeight.w600,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  GestureDetector(
                                    onTap: _handlePickPhoto,
                                    child: CustomPaint(
                                      painter: DashedRectPainter(
                                        color: AppTheme.hairlineStrong,
                                        strokeWidth: 1.2,
                                        gap: 5.0,
                                        radius: 12,
                                      ),
                                      child: Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 20,
                                          horizontal: 12,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppTheme.surfaceSubtle,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Container(
                                              width: 44,
                                              height: 44,
                                              decoration: BoxDecoration(
                                                color: AppTheme.card,
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                border: Border.all(
                                                  color: AppTheme.hairline,
                                                ),
                                              ),
                                              child: const Icon(
                                                Icons.image_outlined,
                                                color: AppTheme.accent,
                                                size: 22,
                                              ),
                                            ),
                                            const SizedBox(height: 10),
                                            Text(
                                              uploadTitle,
                                              textAlign: TextAlign.center,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTheme.sans(
                                                size: 14,
                                                weight: FontWeight.w600,
                                                color: uploadTitleColor,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'Format JPG, PNG (Maks. 2MB)',
                                              textAlign: TextAlign.center,
                                              style: AppTheme.sans(
                                                size: 12,
                                                color: AppTheme.textMuted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            Container(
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
                                    'Nama Makanan / Menu',
                                    style: AppTheme.sans(
                                      size: 13,
                                      weight: FontWeight.w600,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: AppTheme.surfaceSubtle,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: AppTheme.hairlineStrong,
                                      ),
                                    ),
                                    child: TextField(
                                      key: const ValueKey('menu_name_input'),
                                      controller: _nameController,
                                      style: AppTheme.sans(
                                        size: 14,
                                        weight: FontWeight.w500,
                                        color: AppTheme.textPrimary,
                                      ),
                                      decoration: InputDecoration(
                                        hintText: 'Contoh: Mie Tarempa Spesial',
                                        hintStyle: AppTheme.sans(
                                          size: 14,
                                          color: AppTheme.textMuted,
                                        ),
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 12,
                                        ),
                                        border: InputBorder.none,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Harga Makanan / Menu',
                                    style: AppTheme.sans(
                                      size: 13,
                                      weight: FontWeight.w600,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: AppTheme.surfaceSubtle,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: AppTheme.hairlineStrong,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          height: double.infinity,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                          ),
                                          alignment: Alignment.center,
                                          decoration: const BoxDecoration(
                                            color: AppTheme.surfaceRaised,
                                            borderRadius:
                                                BorderRadius.horizontal(
                                              left: Radius.circular(9),
                                            ),
                                          ),
                                          child: Text(
                                            'Rp',
                                            style: AppTheme.display(
                                              size: 14,
                                              weight: FontWeight.w600,
                                              color: AppTheme.textPrimary,
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          child: TextField(
                                            key: const ValueKey(
                                              'menu_price_input',
                                            ),
                                            controller: _priceController,
                                            keyboardType: TextInputType.number,
                                            inputFormatters: [
                                              FilteringTextInputFormatter
                                                  .digitsOnly,
                                            ],
                                            style: AppTheme.display(
                                              size: 14,
                                              weight: FontWeight.w600,
                                              color: AppTheme.textPrimary,
                                              tabular: true,
                                            ),
                                            decoration: InputDecoration(
                                              hintText: 'Contoh: 25000',
                                              hintStyle: AppTheme.sans(
                                                size: 14,
                                                color: AppTheme.textMuted,
                                              ),
                                              contentPadding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 14,
                                                vertical: 12,
                                              ),
                                              border: InputBorder.none,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Kategori Makanan',
                                    style: AppTheme.sans(
                                      size: 13,
                                      weight: FontWeight.w600,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      for (final cat in categories)
                                        _buildCategoryChip(cat),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            Container(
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
                                    'Pengaturan Slot Mesin',
                                    style: AppTheme.sans(
                                      size: 13,
                                      weight: FontWeight.w600,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Konfigurasi kapasitas tray mesin',
                                    style: AppTheme.sans(
                                      size: 12,
                                      color: AppTheme.textMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.surfaceSubtle,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: AppTheme.hairline,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Tambah Stok',
                                          style: AppTheme.sans(
                                            size: 12,
                                            weight: FontWeight.w500,
                                            color: AppTheme.textSecondary,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            GestureDetector(
                                              onTap: () {
                                                if (_stockCount > 0) {
                                                  setState(() {
                                                    _stockCount =
                                                        _stockCount - 1;
                                                  });
                                                }
                                              },
                                              child: Container(
                                                width: 40,
                                                height: 36,
                                                decoration: BoxDecoration(
                                                  color: AppTheme.card,
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  border: Border.all(
                                                    color:
                                                        AppTheme.hairlineStrong,
                                                  ),
                                                ),
                                                child: const Icon(
                                                  Icons.remove,
                                                  size: 16,
                                                  color: AppTheme.textPrimary,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              '$_stockCount',
                                              style: AppTheme.display(
                                                size: 20,
                                                weight: FontWeight.w600,
                                                color: AppTheme.textPrimary,
                                                tabular: true,
                                              ),
                                            ),
                                            GestureDetector(
                                              onTap: () {
                                                if (_stockCount < 10) {
                                                  setState(() {
                                                    _stockCount =
                                                        _stockCount + 1;
                                                  });
                                                }
                                              },
                                              child: Container(
                                                width: 40,
                                                height: 36,
                                                decoration: BoxDecoration(
                                                  color: AppTheme.card,
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  border: Border.all(
                                                    color:
                                                        AppTheme.hairlineStrong,
                                                  ),
                                                ),
                                                child: const Icon(
                                                  Icons.add,
                                                  size: 16,
                                                  color: AppTheme.textPrimary,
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
                            const SizedBox(height: 24),
                            SizedBox(
                              height: 48,
                              child: ElevatedButton.icon(
                                onPressed: _handleSimpanMenu,
                                icon: const Icon(
                                  Icons.check_rounded,
                                  size: 18,
                                  color: Colors.white,
                                ),
                                label: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'Simpan Menu',
                                    style: AppTheme.sans(
                                      size: 15,
                                      weight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.accent,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            OperatorBottomNav(
              currentIndex: 1,
              onTap: _handleTabNavigation,
            ),
          ],
        ),
      ),
    );
  }
}
