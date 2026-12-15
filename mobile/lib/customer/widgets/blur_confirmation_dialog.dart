import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';

import '../../shared/theme/app_theme.dart';

Future<T?> showBlurModal<T>({
  required BuildContext context,
  required Widget child,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'BlurConfirmationDialog',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      final screenWidth = MediaQuery.sizeOf(dialogContext).width;
      final maxAvailable = max(0.0, screenWidth - 48.0);
      final targetWidth = screenWidth < 600 ? maxAvailable : screenWidth * 0.80;
      final dialogWidth = min(targetWidth, min(480.0, maxAvailable));
      final safeMinWidth = min(280.0, dialogWidth);

      return PopScope(
        canPop: false,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(color: Colors.black.withValues(alpha: 0.46)),
              ),
            ),
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: dialogWidth,
                    minWidth: safeMinWidth,
                  ),
                  child: child,
                ),
              ),
            ),
          ],
        ),
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.97, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class BlurConfirmationDialog extends StatelessWidget {
  final Key? dialogKey;
  final String title;
  final String description;
  final Widget? summaryContent;
  final String primaryButtonText;
  final VoidCallback onPrimaryPressed;
  final Key? primaryButtonKey;
  final String secondaryButtonText;
  final VoidCallback onSecondaryPressed;
  final Key? secondaryButtonKey;
  final Axis buttonsAxis;

  const BlurConfirmationDialog({
    super.key,
    this.dialogKey,
    required this.title,
    required this.description,
    this.summaryContent,
    required this.primaryButtonText,
    required this.onPrimaryPressed,
    this.primaryButtonKey,
    required this.secondaryButtonText,
    required this.onSecondaryPressed,
    this.secondaryButtonKey,
    this.buttonsAxis = Axis.vertical,
  });

  Widget _buildPrimaryButton() {
    return SizedBox(
      height: 48,
      child: ElevatedButton(
        key: primaryButtonKey,
        onPressed: onPrimaryPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: CustomerTheme.accent,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: Text(
          primaryButtonText,
          textAlign: TextAlign.center,
          style: CustomerTheme.sans(
            size: 15,
            weight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildSecondaryButton() {
    return SizedBox(
      height: 48,
      child: OutlinedButton(
        key: secondaryButtonKey,
        onPressed: onSecondaryPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: CustomerTheme.surfaceRaised,
          foregroundColor: CustomerTheme.textPrimary,
          side: const BorderSide(
            color: CustomerTheme.hairlineStrong,
            width: 1.0,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: Text(
          secondaryButtonText,
          textAlign: TextAlign.center,
          style: CustomerTheme.sans(
            size: 15,
            weight: FontWeight.w500,
            color: CustomerTheme.textPrimary,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final hPad = screenWidth < 370 ? 16.0 : 24.0;

    return Material(
      color: Colors.transparent,
      child: Container(
        key: dialogKey,
        padding: EdgeInsets.all(hPad),
        decoration: BoxDecoration(
          color: CustomerTheme.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: CustomerTheme.hairline),
          boxShadow: CustomerTheme.floatingShadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: CustomerTheme.display(
                size: 20,
                weight: FontWeight.w600,
                color: CustomerTheme.textPrimary,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              style: CustomerTheme.sans(
                size: 14,
                weight: FontWeight.w400,
                color: CustomerTheme.textSecondary,
                height: 1.45,
              ),
            ),
            if (summaryContent != null) ...[
              const SizedBox(height: 16),
              summaryContent!,
            ],
            const SizedBox(height: 24),
            if (buttonsAxis == Axis.horizontal)
              Row(
                children: [
                  Expanded(child: _buildSecondaryButton()),
                  const SizedBox(width: 12),
                  Expanded(child: _buildPrimaryButton()),
                ],
              )
            else ...[
              _buildPrimaryButton(),
              const SizedBox(height: 8),
              _buildSecondaryButton(),
            ],
          ],
        ),
      ),
    );
  }
}
