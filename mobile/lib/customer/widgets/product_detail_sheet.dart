import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../shared/utils/app_responsive.dart';
import '../../shared/theme/app_theme.dart';
import '../models/kiosk_order_session_model.dart';
import '../models/product_model.dart';
import '../services/kiosk_api_service.dart';
import 'blur_confirmation_dialog.dart';

class ProductCheckoutResult {
  final KioskOrderSession? orderSession;
  final int offlineTotal;

  const ProductCheckoutResult._({
    this.orderSession,
    required this.offlineTotal,
  });

  const ProductCheckoutResult.live(KioskOrderSession session)
    : this._(orderSession: session, offlineTotal: 0);

  const ProductCheckoutResult.offline(int total)
    : this._(orderSession: null, offlineTotal: total);

  bool get isLiveSession => orderSession != null;
}

class ProductDetailSheet extends StatefulWidget {
  final ProductItem product;

  const ProductDetailSheet({super.key, required this.product});

  static Future<ProductCheckoutResult?> show(
    BuildContext context, {
    required ProductItem product,
  }) {
    return showModalBottomSheet<ProductCheckoutResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.46),
      constraints: const BoxConstraints(maxWidth: 680),
      builder: (sheetContext) => ProductDetailSheet(product: product),
    );
  }

  @override
  State<ProductDetailSheet> createState() => _ProductDetailSheetState();
}

class _ProductDetailSheetState extends State<ProductDetailSheet> {
  bool _isSubmittingCheckout = false;

  Widget _buildHeroImage(double height) {
    final path = widget.product.imagePath;

    Widget fallback() => Container(
      color: CustomerTheme.surfaceRaised,
      child: const Center(
        child: Icon(
          Icons.restaurant_outlined,
          size: 40,
          color: CustomerTheme.textMuted,
        ),
      ),
    );

    final Widget imageWidget = path.trim().isEmpty
        ? fallback()
        : (path.startsWith('http://') || path.startsWith('https://'))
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

    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CustomerTheme.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: imageWidget,
    );
  }

  Widget _buildConfirmationSummary(ProductItem product) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CustomerTheme.surfaceSubtle,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CustomerTheme.hairline, width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Menu',
                style: CustomerTheme.sans(
                  size: 13,
                  weight: FontWeight.w400,
                  color: CustomerTheme.textMuted,
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  product.name,
                  textAlign: TextAlign.right,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: CustomerTheme.sans(
                    size: 14,
                    weight: FontWeight.w600,
                    color: CustomerTheme.textPrimary,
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
                'Jumlah',
                style: CustomerTheme.sans(
                  size: 13,
                  weight: FontWeight.w400,
                  color: CustomerTheme.textMuted,
                ),
              ),
              Text(
                '1 Porsi',
                style: CustomerTheme.display(
                  size: 14,
                  weight: FontWeight.w600,
                  color: CustomerTheme.textPrimary,
                  tabular: true,
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(
              height: 1,
              thickness: 1,
              color: CustomerTheme.hairline,
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Total pembayaran',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: CustomerTheme.sans(
                    size: 14,
                    weight: FontWeight.w500,
                    color: CustomerTheme.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    product.formattedPrice,
                    style: CustomerTheme.display(
                      size: 18,
                      weight: FontWeight.w600,
                      color: CustomerTheme.accent,
                      tabular: true,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _handleBuyPressed() async {
    if (_isSubmittingCheckout || widget.product.isOutOfStock) return;

    final product = widget.product;

    final confirmed = await showBlurModal<bool>(
      context: context,
      child: BlurConfirmationDialog(
        dialogKey: const ValueKey('order_confirmation_dialog'),
        title: 'Konfirmasi pesanan',
        description: 'Pastikan pilihan hidangan sudah sesuai sebelum lanjut ke pembayaran QRIS.',
        summaryContent: _buildConfirmationSummary(product),
        primaryButtonText: 'Lanjut ke Pembayaran',
        primaryButtonKey: const ValueKey('confirm_order_button'),
        onPrimaryPressed: () => Navigator.of(context).pop(true),
        secondaryButtonText: 'Batal',
        secondaryButtonKey: const ValueKey('cancel_order_confirmation_button'),
        onSecondaryPressed: () => Navigator.of(context).pop(false),
      ),
    );

    if (!mounted || confirmed != true) return;

    if (product.menuId == null) {
      Navigator.of(context).pop(ProductCheckoutResult.offline(product.price));
      return;
    }

    setState(() => _isSubmittingCheckout = true);

    try {
      final session = await KioskApiService.instance.checkoutOrder(
        product.menuId!,
      );
      if (!mounted) return;
      Navigator.of(context).pop(ProductCheckoutResult.live(session));
    } on KioskApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.message,
            style: CustomerTheme.sans(
              size: 13,
              weight: FontWeight.w500,
              color: Colors.white,
            ),
          ),
          backgroundColor: CustomerTheme.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
      setState(() => _isSubmittingCheckout = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final responsive = AppResponsive.of(context);
    final product = widget.product;
    final isCompact = responsive.isCompact;
    final hPad = isCompact ? 16.0 : 24.0;
    final maxSheetHeight = screenSize.height * 0.88;
    final imageHeight = math.min(
      isCompact ? 208.0 : 264.0,
      screenSize.height * 0.32,
    );
    final descriptionText = (product.description?.trim().isNotEmpty == true)
        ? product.description!.trim()
        : 'Sajian hangat Smart H-EAT siap dipanaskan langsung dari mesin.';

    return ConstrainedBox(
      key: const ValueKey('product_detail_sheet'),
      constraints: BoxConstraints(maxHeight: maxSheetHeight),
      child: Material(
        color: CustomerTheme.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 4),
                child: Row(
                  children: [
                    const SizedBox(width: 36),
                    Expanded(
                      child: Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: CustomerTheme.hairlineStrong,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 36,
                      height: 36,
                      child: IconButton(
                        key: const ValueKey('close_detail_sheet_button'),
                        padding: EdgeInsets.zero,
                        onPressed: _isSubmittingCheckout
                            ? null
                            : () => Navigator.of(context).pop(),
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 20,
                          color: CustomerTheme.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeroImage(imageHeight),
                      const SizedBox(height: 16),
                      Text(
                        product.name,
                        style: CustomerTheme.display(
                          size: isCompact ? 20 : 24,
                          weight: FontWeight.w600,
                          color: CustomerTheme.textPrimary,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          product.formattedPrice,
                          style: CustomerTheme.display(
                            size: isCompact ? 28 : 32,
                            weight: FontWeight.w600,
                            color: CustomerTheme.accent,
                            tabular: true,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: CustomerTheme.surfaceSubtle,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: CustomerTheme.hairline),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Deskripsi Menu',
                              style: CustomerTheme.sans(
                                size: 13,
                                weight: FontWeight.w600,
                                color: CustomerTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              descriptionText,
                              style: CustomerTheme.sans(
                                size: 14,
                                weight: FontWeight.w400,
                                color: CustomerTheme.textSecondary,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        key: const ValueKey('product_stock_info'),
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: product.isOutOfStock
                              ? CustomerTheme.dangerSoft
                              : CustomerTheme.accentSoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: product.isOutOfStock
                                ? CustomerTheme.dangerHairline
                                : CustomerTheme.accentHairline,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Sisa Stok',
                                  style: CustomerTheme.sans(
                                    size: 13,
                                    weight: FontWeight.w800,
                                    color: product.isOutOfStock
                                        ? CustomerTheme.danger
                                        : CustomerTheme.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: Text(
                                  product.isOutOfStock
                                      ? 'Stok Habis'
                                      : '${product.stock ?? 10} Porsi',
                                  style: CustomerTheme.display(
                                    size: 14,
                                    weight: FontWeight.w600,
                                    color: product.isOutOfStock
                                        ? CustomerTheme.danger
                                        : CustomerTheme.accent,
                                    tabular: true,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                width: double.infinity,
                padding: EdgeInsets.fromLTRB(
                  hPad,
                  12,
                  hPad,
                  isCompact ? 16 : 20,
                ),
                decoration: const BoxDecoration(
                  color: CustomerTheme.card,
                  border: Border(
                    top: BorderSide(color: CustomerTheme.hairline, width: 1),
                  ),
                ),
                child: SizedBox(
                  height: isCompact ? 48 : 52,
                  child: ElevatedButton(
                    key: const ValueKey('buy_now_button'),
                    onPressed: (product.isOutOfStock || _isSubmittingCheckout)
                        ? null
                        : _handleBuyPressed,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: CustomerTheme.accent,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: CustomerTheme.surfaceRaised,
                      disabledForegroundColor: CustomerTheme.textMuted,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: _isSubmittingCheckout
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Beli Sekarang',
                              style: CustomerTheme.sans(
                                size: isCompact ? 15 : 16,
                                weight: FontWeight.w600,
                                color: Colors.white,
                                tabular: true,
                              ),
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
