import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_heat/customer/screens/menu_screen.dart';
import 'package:smart_heat/customer/screens/payment_screen.dart';
import 'package:smart_heat/customer/screens/screensaver_screen.dart';
import 'package:smart_heat/customer/widgets/category_filter.dart';
import 'package:smart_heat/customer/widgets/product_detail_sheet.dart';
import 'package:smart_heat/shared/utils/app_responsive.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  void setViewport(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  test('AppResponsive computes adaptive columns across portrait widths', () {
    const phone = AppResponsive(width: 360, height: 760);
    const smallTablet = AppResponsive(width: 720, height: 1280);
    const mediumTablet = AppResponsive(width: 800, height: 1280);
    const largeKiosk = AppResponsive(width: 1080, height: 1920);

    expect(phone.isCompact, isTrue);
    expect(phone.gridColumns, 2);

    expect(smallTablet.isMedium, isTrue);
    expect(smallTablet.gridColumns, 2);

    expect(mediumTablet.gridColumns, 3);

    expect(largeKiosk.isExpanded, isTrue);
    expect(largeKiosk.gridColumns, 4);
  });

  testWidgets(
    'Compact phone (360x760 and 320x640) renders full Customer bottom sheet -> confirm -> QR flow without overflow',
    (WidgetTester tester) async {
      setViewport(tester, const Size(360, 760));

      await tester.pumpWidget(const MaterialApp(home: ScreensaverScreen()));
      await tester.pump();
      expect(tester.takeException(), isNull);

      String selectedCat = 'Semua';
      const dbCategories = [
        'Semua',
        'Mie Tarempa Kering',
        'Mie Tarempa Basah',
        'Mie Tarempa Lembab',
        'Mie Tarempa Goreng',
        'Mie Tarempa Rebus',
      ];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CategoryFilter(
              categories: dbCategories,
              selectedCategory: selectedCat,
              onCategorySelected: (c) => selectedCat = c,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(SingleChildScrollView), findsOneWidget);

      setViewport(tester, const Size(320, 640));
      await tester.pumpWidget(const MaterialApp(home: MenuScreen()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Mie Tarempa Lembab Seafood'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(ProductDetailSheet), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('buy_now_button')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const ValueKey('order_confirmation_dialog')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('confirm_order_button')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(PaymentPage), findsOneWidget);
      expect(find.byKey(const ValueKey('qr_code_container')), findsOneWidget);
    },
  );

  testWidgets(
    'Large Kiosk portrait (1080x1920) renders 4-column grid and centered bottom sheet drawer without overflow',
    (WidgetTester tester) async {
      setViewport(tester, const Size(1080, 1920));

      await tester.pumpWidget(const MaterialApp(home: MenuScreen()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final grid = tester.widget<SliverGrid>(find.byType(SliverGrid));
      final delegate =
          grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
      expect(delegate.crossAxisCount, 4);

      await tester.tap(find.text('Mie Tarempa Lembab Seafood'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(ProductDetailSheet), findsOneWidget);
      expect(find.byKey(const ValueKey('buy_now_button')), findsOneWidget);
    },
  );
}
