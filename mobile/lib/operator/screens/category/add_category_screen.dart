import 'package:flutter/material.dart';

import '../../../shared/theme/app_theme.dart';
import '../../../shared/utils/app_responsive.dart';
import '../../models/category_model.dart';
import '../../providers/operator_provider.dart';
import '../../widgets/operator_bottom_nav.dart';
import '../../widgets/operator_header.dart';

class AddCategoryScreen extends StatefulWidget {
  final VoidCallback? onBack;
  final ValueChanged<int>? onNavigateTab;

  const AddCategoryScreen({
    super.key,
    this.onBack,
    this.onNavigateTab,
  });

  @override
  State<AddCategoryScreen> createState() => _AddCategoryScreenState();
}

class _AddCategoryScreenState extends State<AddCategoryScreen> {
  final TextEditingController _categoryInputController =
      TextEditingController();
  final OperatorProvider _service = OperatorProvider();

  late List<CategoryModel> _localCategories;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  void _loadCategories() {
    final copied = <CategoryModel>[];
    for (final cat in _service.categories) {
      copied.add(cat.copyWith());
    }
    _localCategories = copied;
  }

  bool get _hasUnsavedChanges {
    final original = _service.categories;
    if (_localCategories.length != original.length) {
      return true;
    }
    for (int i = 0; i < _localCategories.length; i++) {
      if (_localCategories[i].categoryId != original[i].categoryId ||
          _localCategories[i].name != original[i].name) {
        return true;
      }
    }
    return false;
  }

  bool _isCategoryNameTaken(String candidateName, {int? ignoreIndex}) {
    final normalized = candidateName.toLowerCase();
    for (int i = 0; i < _localCategories.length; i++) {
      if (ignoreIndex != null && i == ignoreIndex) {
        continue;
      }
      if (_localCategories[i].name.trim().toLowerCase() == normalized) {
        return true;
      }
    }
    return false;
  }

  int _computeNextCategoryId() {
    if (_localCategories.isEmpty) {
      return 1;
    }
    int maxId = _localCategories.first.categoryId;
    for (final cat in _localCategories) {
      if (cat.categoryId > maxId) {
        maxId = cat.categoryId;
      }
    }
    return maxId + 1;
  }

  void _handleAddCategory() {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    final text = _categoryInputController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nama kategori tidak boleh kosong'),
          backgroundColor: AppTheme.danger,
        ),
      );
      return;
    }

    if (_isCategoryNameTaken(text)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kategori "$text" sudah terdaftar.'),
          backgroundColor: AppTheme.danger,
        ),
      );
      return;
    }

    setState(() {
      final newId = _computeNextCategoryId();
      _localCategories.add(
        CategoryModel(
          categoryId: newId,
          name: text,
          order: _localCategories.length,
        ),
      );
      _categoryInputController.clear();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Kategori "$text" berhasil ditambahkan ke daftar.'),
        backgroundColor: AppTheme.positive,
      ),
    );
  }

  void _handleEditCategory(int index) {
    final category = _localCategories[index];
    final editController = TextEditingController(text: category.name);

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppTheme.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'Edit Kategori',
            style: AppTheme.display(
              size: 18,
              weight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
          content: Container(
            decoration: BoxDecoration(
              color: AppTheme.surfaceSubtle,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.hairlineStrong),
            ),
            child: TextField(
              controller: editController,
              autofocus: true,
              style: AppTheme.sans(
                size: 14,
                weight: FontWeight.w500,
                color: AppTheme.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: 'Nama Kategori',
                hintStyle: AppTheme.sans(
                  size: 14,
                  color: AppTheme.textMuted,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                border: InputBorder.none,
              ),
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
                backgroundColor: AppTheme.accent,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () {
                final newName = editController.text.trim();
                if (newName.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Nama kategori tidak boleh kosong'),
                      backgroundColor: AppTheme.danger,
                    ),
                  );
                  return;
                }

                if (_isCategoryNameTaken(newName, ignoreIndex: index)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Kategori "$newName" sudah terdaftar.'),
                      backgroundColor: AppTheme.danger,
                    ),
                  );
                  return;
                }

                setState(() {
                  _localCategories[index].name = newName;
                });
                Navigator.pop(dialogContext);

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Kategori diperbarui menjadi "$newName".'),
                    backgroundColor: AppTheme.positive,
                  ),
                );
              },
              child: Text(
                'Simpan',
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

  void _handleDeleteCategory(int index) {
    final category = _localCategories[index];
    int activeMenuCount = 0;
    for (final menu in _service.menus) {
      if (menu.categoryId == category.categoryId) {
        activeMenuCount = activeMenuCount + 1;
      }
    }

    if (activeMenuCount > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Kategori "${category.name}" tidak dapat dihapus karena masih digunakan oleh $activeMenuCount menu aktif.',
          ),
          backgroundColor: AppTheme.danger,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppTheme.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'Hapus Kategori',
            style: AppTheme.display(
              size: 18,
              weight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
          content: Text(
            'Apakah Anda yakin ingin menghapus kategori "${category.name}"?',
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
              onPressed: () {
                Navigator.pop(dialogContext);
                setState(() {
                  _localCategories.removeAt(index);
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Kategori "${category.name}" dihapus dari daftar.',
                    ),
                    backgroundColor: AppTheme.textPrimary,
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

  Future<void> _saveChanges() async {
    for (int i = 0; i < _localCategories.length; i++) {
      _localCategories[i].order = i;
    }
    final error = await _service.saveCategoriesRemote(_localCategories);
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
      const SnackBar(
        content: Text('Perubahan kategori berhasil disimpan.'),
        backgroundColor: AppTheme.positive,
      ),
    );

    if (widget.onBack != null) {
      widget.onBack!();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _handleCancel() {
    if (_hasUnsavedChanges) {
      showDialog(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: AppTheme.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Text(
              'Batalkan Perubahan?',
              style: AppTheme.display(
                size: 18,
                weight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            content: Text(
              'Perubahan urutan atau data kategori belum disimpan. Apakah Anda yakin ingin membatalkan?',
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
                  'Lanjut Mengubah',
                  style: AppTheme.sans(
                    size: 14,
                    weight: FontWeight.w500,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.accent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () {
                  Navigator.pop(dialogContext);
                  if (widget.onBack != null) {
                    widget.onBack!();
                  } else {
                    Navigator.of(context).maybePop();
                  }
                },
                child: Text(
                  'Ya, Batalkan',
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
    } else {
      if (widget.onBack != null) {
        widget.onBack!();
      } else {
        Navigator.of(context).maybePop();
      }
    }
  }

  @override
  void dispose() {
    _categoryInputController.dispose();
    super.dispose();
  }

  void _handleTabNavigation(int index) {
    Navigator.of(context).pop();
    if (widget.onNavigateTab != null) {
      widget.onNavigateTab!(index);
    }
  }

  @override
  Widget build(BuildContext context) {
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
                              title: 'Tambah Kategori Baru',
                              onBack: _handleCancel,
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
                                    'Nama Kategori Baru',
                                    style: AppTheme.sans(
                                      size: 13,
                                      weight: FontWeight.w600,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Container(
                                          height: 48,
                                          decoration: BoxDecoration(
                                            color: AppTheme.surfaceSubtle,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: Border.all(
                                              color: AppTheme.hairlineStrong,
                                            ),
                                          ),
                                          child: TextField(
                                            controller:
                                                _categoryInputController,
                                            style: AppTheme.sans(
                                              size: 14,
                                              weight: FontWeight.w500,
                                              color: AppTheme.textPrimary,
                                            ),
                                            decoration: InputDecoration(
                                              hintText: 'Contoh: Minuman Hangat',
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
                                            onSubmitted: (value) {
                                              _handleAddCategory();
                                            },
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      SizedBox(
                                        height: 48,
                                        child: ElevatedButton.icon(
                                          onPressed: _handleAddCategory,
                                          icon: const Icon(
                                            Icons.add,
                                            size: 18,
                                            color: Colors.white,
                                          ),
                                          label: Text(
                                            'Tambah',
                                            style: AppTheme.sans(
                                              size: 14,
                                              weight: FontWeight.w600,
                                              color: Colors.white,
                                            ),
                                          ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppTheme.accent,
                                            foregroundColor: Colors.white,
                                            elevation: 0,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                            ),
                                          ),
                                        ),
                                      ),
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
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Daftar Kategori Aktif',
                                              style: AppTheme.sans(
                                                size: 14,
                                                weight: FontWeight.w600,
                                                color: AppTheme.textPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Wrap(
                                              crossAxisAlignment:
                                                  WrapCrossAlignment.center,
                                              children: [
                                                Text(
                                                  'Tahan ikon ',
                                                  style: AppTheme.sans(
                                                    size: 12,
                                                    color: AppTheme.textMuted,
                                                  ),
                                                ),
                                                const Icon(
                                                  Icons.drag_indicator_rounded,
                                                  size: 14,
                                                  color: AppTheme.textMuted,
                                                ),
                                                Text(
                                                  ' untuk mengurutkan tampilan menu',
                                                  style: AppTheme.sans(
                                                    size: 12,
                                                    color: AppTheme.textMuted,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppTheme.surfaceRaised,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          border: Border.all(
                                            color: AppTheme.hairline,
                                          ),
                                        ),
                                        child: Text(
                                          '${_localCategories.length} Kategori',
                                          style: AppTheme.display(
                                            size: 12,
                                            weight: FontWeight.w600,
                                            color: AppTheme.textSecondary,
                                            tabular: true,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  if (_localCategories.isEmpty)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 24,
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        'Belum ada kategori aktif. Tambahkan kategori baru di atas.',
                                        textAlign: TextAlign.center,
                                        style: AppTheme.sans(
                                          size: 13,
                                          color: AppTheme.textSecondary,
                                        ),
                                      ),
                                    )
                                  else
                                    ReorderableListView.builder(
                                      shrinkWrap: true,
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                      buildDefaultDragHandles: false,
                                      itemCount: _localCategories.length,
                                      onReorderItem: (oldIndex, newIndex) {
                                        setState(() {
                                          final item = _localCategories
                                              .removeAt(oldIndex);
                                          _localCategories.insert(
                                            newIndex,
                                            item,
                                          );
                                        });
                                      },
                                      itemBuilder: (context, index) {
                                        final cat = _localCategories[index];
                                        return Container(
                                          key: ValueKey(cat.categoryId),
                                          margin: const EdgeInsets.only(
                                            bottom: 8,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 12,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppTheme.surfaceSubtle,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: Border.all(
                                              color: AppTheme.hairline,
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              ReorderableDragStartListener(
                                                index: index,
                                                child: const Icon(
                                                  Icons.drag_indicator_rounded,
                                                  color: AppTheme.textMuted,
                                                  size: 20,
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Text(
                                                  cat.name,
                                                  style: AppTheme.sans(
                                                    size: 14,
                                                    weight: FontWeight.w500,
                                                    color: AppTheme.textPrimary,
                                                  ),
                                                ),
                                              ),
                                              IconButton(
                                                icon: const Icon(
                                                  Icons.edit_outlined,
                                                  color: AppTheme.textSecondary,
                                                  size: 18,
                                                ),
                                                padding: EdgeInsets.zero,
                                                constraints:
                                                    const BoxConstraints(),
                                                onPressed: () {
                                                  _handleEditCategory(index);
                                                },
                                              ),
                                              const SizedBox(width: 14),
                                              IconButton(
                                                icon: const Icon(
                                                  Icons.delete_outline_rounded,
                                                  color: AppTheme.danger,
                                                  size: 19,
                                                ),
                                                padding: EdgeInsets.zero,
                                                constraints:
                                                    const BoxConstraints(),
                                                onPressed: () {
                                                  _handleDeleteCategory(index);
                                                },
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),
                            SizedBox(
                              height: 48,
                              child: ElevatedButton.icon(
                                onPressed: _saveChanges,
                                icon: const Icon(
                                  Icons.check_rounded,
                                  size: 18,
                                  color: Colors.white,
                                ),
                                label: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'Simpan Perubahan',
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
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 48,
                              child: OutlinedButton(
                                onPressed: _handleCancel,
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(
                                    color: AppTheme.hairlineStrong,
                                    width: 1,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  backgroundColor: AppTheme.card,
                                ),
                                child: Text(
                                  'Batal',
                                  style: AppTheme.sans(
                                    size: 14,
                                    weight: FontWeight.w600,
                                    color: AppTheme.textSecondary,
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
