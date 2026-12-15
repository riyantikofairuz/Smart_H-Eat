import 'package:flutter/material.dart';

import '../../shared/utils/app_responsive.dart';
import '../../shared/theme/app_theme.dart';
import 'smart_heat_logo.dart';

class SmartHeatHeader extends StatelessWidget {
  static const String defaultBannerAssetPath =
      'assets/images/Logo-Smart-Heat-Banner-Transparent.png';

  final String bannerAssetPath;
  final BoxFit fit;
  final VoidCallback? onBack;

  const SmartHeatHeader({
    super.key,
    this.bannerAssetPath = defaultBannerAssetPath,
    this.fit = BoxFit.contain,
    this.onBack,
  });

  Widget _buildFallbackLogo(double bannerHeight) {
    return Container(
      height: bannerHeight,
      width: double.infinity,
      color: CustomerTheme.card,
      alignment: Alignment.center,
      child: SmartHeatLogo(size: bannerHeight),
    );
  }

  Widget _buildBannerContent(double bannerHeight) {
    final path = bannerAssetPath.trim();
    if (path.isEmpty) {
      return _buildFallbackLogo(bannerHeight);
    }

    if (path.startsWith('http://') || path.startsWith('https://')) {
      return Image.network(
        path,
        key: const ValueKey('smart_heat_header_banner'),
        width: double.infinity,
        height: bannerHeight,
        fit: fit,
        alignment: Alignment.center,
        errorBuilder: (context, error, stackTrace) {
          return _buildFallbackLogo(bannerHeight);
        },
      );
    }

    return Image.asset(
      path,
      key: const ValueKey('smart_heat_header_banner'),
      width: double.infinity,
      height: bannerHeight,
      fit: fit,
      alignment: Alignment.center,
      errorBuilder: (context, error, stackTrace) {
        return _buildFallbackLogo(bannerHeight);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final responsive = AppResponsive.of(context);
    final hPad = responsive.horizontalPadding;

    double vPad = 12.0;
    if (responsive.isCompact) {
      vPad = 8.0;
    }

    double bannerHeight = 68.0;
    if (responsive.isCompact) {
      bannerHeight = 56.0;
    } else if (responsive.isExpanded) {
      bannerHeight = 76.0;
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
      decoration: const BoxDecoration(
        color: CustomerTheme.card,
        border: Border(
          bottom: BorderSide(color: CustomerTheme.hairline, width: 1.0),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppResponsive.maxContentWidth,
            ),
            child: Row(
              children: [
                if (onBack != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: onBack,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: CustomerTheme.surfaceRaised,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: CustomerTheme.hairline,
                            ),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.arrow_back_rounded,
                              color: CustomerTheme.textPrimary,
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  child: SizedBox(
                    height: bannerHeight,
                    child: _buildBannerContent(bannerHeight),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
