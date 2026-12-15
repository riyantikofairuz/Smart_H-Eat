import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_heat/customer/data/dummy_data.dart';
import 'package:smart_heat/customer/screens/menu_screen.dart';
import 'package:smart_heat/customer/screens/payment_screen.dart';
import 'package:smart_heat/customer/screens/screensaver_screen.dart';
import 'package:smart_heat/customer/widgets/product_detail_sheet.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  void configureTabletSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  testWidgets('Navigation from SCR-01 Screensaver to SCR-02 MenuScreen', (
    WidgetTester tester,
  ) async {
    configureTabletSize(tester);
    await tester.pumpWidget(const MaterialApp(home: ScreensaverScreen()));

    await tester.tap(find.byType(GestureDetector).first);
    await tester.pumpAndSettle();

    expect(find.byType(MenuScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('smart_heat_header_banner')), findsOneWidget);
  });

  testWidgets('MenuScreen renders banner header without cart icon or extra text and shows categories', (
    WidgetTester tester,
  ) async {
    configureTabletSize(tester);
    await tester.pumpWidget(const MaterialApp(home: MenuScreen()));

    expect(find.byKey(const ValueKey('smart_heat_header_banner')), findsOneWidget);
    expect(find.text('Pilih Hidangan'), findsNothing);
    expect(find.byIcon(Icons.shopping_cart_outlined), findsNothing);
    expect(find.byKey(const ValueKey('cart_badge')), findsNothing);
    expect(find.text('Kategori makanan'), findsOneWidget);

    for (final cat in DummyData.categories) {
      expect(find.text(cat), findsOneWidget);
    }

    expect(find.text('Mie Tarempa Lembab Seafood'), findsOneWidget);
  });

  testWidgets('Category filtering updates displayed products', (
    WidgetTester tester,
  ) async {
    configureTabletSize(tester);
    await tester.pumpWidget(const MaterialApp(home: MenuScreen()));

    await tester.tap(find.text('Kering'));
    await tester.pumpAndSettle();

    expect(find.text('Mie Tarempa Kering Seafood'), findsOneWidget);
    expect(find.text('Mie Tarempa Kering Spesial'), findsOneWidget);
    expect(find.text('Mie Tarempa Basah Seafood'), findsNothing);

    await tester.tap(find.text('Basah'));
    await tester.pumpAndSettle();

    expect(find.text('Mie Tarempa Basah Seafood'), findsOneWidget);
    expect(find.text('Mie Tarempa Basah Spesial'), findsOneWidget);
    expect(find.text('Mie Tarempa Kering Seafood'), findsNothing);

    await tester.tap(find.text('Semua'));
    await tester.pumpAndSettle();

    expect(find.text('Mie Tarempa Lembab Seafood'), findsOneWidget);
    expect(find.text('Mie Tarempa Kering Seafood'), findsOneWidget);
  });

  testWidgets('Banner carousel auto-slide loop behavior', (
    WidgetTester tester,
  ) async {
    configureTabletSize(tester);
    await tester.pumpWidget(const MaterialApp(home: MenuScreen()));

    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 600));

    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 600));

    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byType(MenuScreen), findsOneWidget);
  });

  testWidgets(
    'Tapping product opens bottom sheet drawer without variations or quantity controls and closes cleanly',
    (WidgetTester tester) async {
      configureTabletSize(tester);
      await tester.pumpWidget(const MaterialApp(home: MenuScreen()));

      await tester.tap(find.text('Mie Tarempa Lembab Seafood'));
      await tester.pumpAndSettle();

      expect(find.byType(ProductDetailSheet), findsOneWidget);
      expect(find.byKey(const ValueKey('product_detail_sheet')), findsOneWidget);
      expect(find.text('Deskripsi Menu'), findsOneWidget);
      expect(find.byKey(const ValueKey('product_stock_info')), findsOneWidget);
      expect(find.text('Sisa Stok'), findsOneWidget);
      expect(find.text('10 Porsi'), findsOneWidget);
      expect(find.byKey(const ValueKey('buy_now_button')), findsOneWidget);

      expect(
        find.descendant(
          of: find.byKey(const ValueKey('product_detail_sheet')),
          matching: find.text('Lembab'),
        ),
        findsNothing,
      );
      expect(find.text('1 Transaksi • 1 Porsi Siap Panaskan'), findsNothing);
      expect(find.text('Tingkat Kepedasan'), findsNothing);
      expect(find.byIcon(Icons.remove), findsNothing);

      await tester.tap(find.byKey(const ValueKey('close_detail_sheet_button')));
      await tester.pumpAndSettle();

      expect(find.byType(ProductDetailSheet), findsNothing);
      expect(find.byType(MenuScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Buying from bottom sheet shows confirmation dialog and navigates directly to PaymentPage',
    (WidgetTester tester) async {
      configureTabletSize(tester);
      await tester.pumpWidget(const MaterialApp(home: MenuScreen()));

      await tester.tap(find.text('Mie Tarempa Lembab Seafood'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('buy_now_button')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('order_confirmation_dialog')),
        findsOneWidget,
      );
      expect(find.text('1 Porsi'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey('cancel_order_confirmation_button')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('order_confirmation_dialog')),
        findsNothing,
      );
      expect(find.byType(ProductDetailSheet), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('buy_now_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('confirm_order_button')));
      await tester.pumpAndSettle();

      expect(find.byType(PaymentPage), findsOneWidget);
      expect(find.text('Rp 28.000'), findsOneWidget);
    },
  );
}
