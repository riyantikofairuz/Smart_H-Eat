import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_heat/customer/widgets/smart_heat_header.dart';
import 'package:smart_heat/customer/widgets/smart_heat_logo.dart';

void main() {
  group('SmartHeatLogo Tests', () {
    testWidgets('SmartHeatLogo renders Image.asset with correct path and BoxFit.contain', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: SmartHeatLogo(size: 52),
            ),
          ),
        ),
      );

      final imageFinder = find.byType(Image);
      expect(imageFinder, findsOneWidget);

      final imageWidget = tester.widget<Image>(imageFinder);
      expect(imageWidget.image, isA<AssetImage>());
      final assetImage = imageWidget.image as AssetImage;
      expect(assetImage.assetName, 'assets/images/Logo-Smart-Heat-Banner-Transparent.png');
      expect(imageWidget.fit, BoxFit.contain);
      expect(imageWidget.width, 52);
      expect(imageWidget.height, 52);
    });

    testWidgets('SmartHeatHeader displays wide banner image without extra header text', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SmartHeatHeader(),
          ),
        ),
      );

      final bannerFinder = find.byKey(
        const ValueKey('smart_heat_header_banner'),
      );
      expect(bannerFinder, findsOneWidget);

      final bannerImage = tester.widget<Image>(bannerFinder);
      expect(bannerImage.image, isA<AssetImage>());
      final assetImage = bannerImage.image as AssetImage;
      expect(assetImage.assetName, 'assets/images/Logo-Smart-Heat-Banner-Transparent.png');
      expect(bannerImage.width, double.infinity);

      expect(find.text('Pilih Hidangan'), findsNothing);
      expect(find.byIcon(Icons.shopping_cart_outlined), findsNothing);
    });

    testWidgets('SmartHeatHeader renders back button when onBack is provided', (
      WidgetTester tester,
    ) async {
      bool tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SmartHeatHeader(
              onBack: () => tapped = true,
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      expect(tapped, isTrue);
    });
  });
}
