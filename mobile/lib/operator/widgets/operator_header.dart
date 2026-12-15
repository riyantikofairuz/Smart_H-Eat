import 'package:flutter/material.dart';

import '../../shared/theme/app_theme.dart';
import '../../shared/utils/app_responsive.dart';
import '../providers/operator_provider.dart';

class OperatorHeader extends StatelessWidget {
  final String title;
  final bool? showBackButton;
  final bool showBranding;
  final bool showLogoutButton;
  final VoidCallback? onBack;
  final Widget? trailing;

  const OperatorHeader({
    super.key,
    this.title = '',
    this.showBackButton,
    this.showBranding = true,
    this.showLogoutButton = true,
    this.onBack,
    this.trailing,
  });

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppTheme.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'Keluar dari sesi operator?',
            style: AppTheme.display(
              size: 18,
              weight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
          content: Text(
            'Anda akan keluar dari panel operator dan kembali ke halaman masuk.',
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
                Navigator.of(context).popUntil((route) {
                  return route.isFirst;
                });
                OperatorProvider().logout();
              },
              child: Text(
                'Keluar',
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

  Widget _buildLogoutButton(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const Key('operator_logout_button'),
        onTap: () {
          _confirmLogout(context);
        },
        borderRadius: BorderRadius.circular(10),
        child: Tooltip(
          message: 'Keluar',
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
                Icons.logout_rounded,
                size: 16,
                color: AppTheme.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogoImage(double size) {
    return Image.asset(
      'assets/images/Logo-Smart-Heat-Borderless-Transparent.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) {
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppTheme.accentSoft,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(
            Icons.local_fire_department_rounded,
            color: AppTheme.accent,
            size: 18,
          ),
        );
      },
    );
  }

  Widget _buildBrandingRow(
    BuildContext context,
    bool isCompact,
    bool placeTrailingHere,
  ) {
    double logoSize = 36.0;
    if (isCompact) {
      logoSize = 32.0;
    }

    return Row(
      children: [
        _buildLogoImage(logoSize),
        const SizedBox(width: 12),
        Expanded(
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceRaised,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppTheme.accent),
                ),
                child: Text(
                  'Panel Operator',
                  style: AppTheme.sans(
                    size: 11,
                    weight: FontWeight.w500,
                    color: AppTheme.accent,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (placeTrailingHere && trailing != null) ...[
          const SizedBox(width: 8),
          trailing!,
        ],
        if (showLogoutButton) ...[
          const SizedBox(width: 8),
          _buildLogoutButton(context),
        ],
      ],
    );
  }

  void _handleBackTap(BuildContext context) {
    if (onBack != null) {
      onBack!();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final responsive = AppResponsive.of(context);
    final isCompact = responsive.isCompact;
    final hasTitle = title.trim().isNotEmpty;

    bool effectiveShowBack = false;
    if (showBackButton != null) {
      effectiveShowBack = showBackButton!;
    } else if (onBack != null || Navigator.of(context).canPop()) {
      effectiveShowBack = true;
    }

    double titleSize = 22.0;
    if (isCompact) {
      titleSize = 20.0;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showBranding) _buildBrandingRow(context, isCompact, !hasTitle),
        if (showBranding && hasTitle) const SizedBox(height: 16),
        if (hasTitle)
          Row(
            children: [
              if (effectiveShowBack) ...[
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      _handleBackTap(context);
                    },
                    borderRadius: BorderRadius.circular(10),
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
                          Icons.arrow_back_rounded,
                          size: 18,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.display(
                    size: titleSize,
                    weight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                    height: 1.2,
                  ),
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
              ],
            ],
          ),
      ],
    );
  }
}
