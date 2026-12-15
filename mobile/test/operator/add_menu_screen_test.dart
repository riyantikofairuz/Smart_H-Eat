import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_heat/operator/providers/operator_provider.dart';
import 'package:smart_heat/operator/screens/menu/add_menu_screen.dart';

void main() {
  Widget createTestWidget() {
    return const MaterialApp(
      home: AddMenuScreen(),
    );
  }

  group('AddMenuScreen Tests', () {
    testWidgets('Renders all form fields including menu price input', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('Panel Operator'), findsOneWidget);
      expect(find.byKey(const Key('operator_logout_button')), findsOneWidget);
      expect(find.text('Tambah Menu Baru'), findsAtLeastNWidgets(1));

      expect(find.text('Foto Makanan'), findsOneWidget);
      expect(find.text('Unggah foto menu'), findsOneWidget);
      expect(find.text('Format JPG, PNG (Maks. 2MB)'), findsOneWidget);

      expect(find.text('Nama Makanan / Menu'), findsOneWidget);
      expect(find.text('Harga Makanan / Menu'), findsOneWidget);
      expect(find.byKey(const ValueKey('menu_price_input')), findsOneWidget);
      expect(find.text('Kategori Makanan'), findsOneWidget);

      expect(find.text('Pengaturan Slot Mesin'), findsOneWidget);
      expect(find.text('Konfigurasi kapasitas tray mesin'), findsOneWidget);
      expect(find.text('Tambah Stok'), findsOneWidget);
      expect(find.text('10'), findsOneWidget);

      expect(find.text('Simpan & Tambahkan Menu'), findsOneWidget);
    });

    testWidgets('Stepper increments and decrements stock count', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      final stepperText = find.text('10');
      await tester.ensureVisible(stepperText);
      expect(stepperText, findsOneWidget);

      final stepperRemoveFinder = find.byIcon(Icons.remove);
      await tester.ensureVisible(stepperRemoveFinder.first);
      await tester.tap(stepperRemoveFinder.first);
      await tester.pumpAndSettle();
      expect(find.text('9'), findsOneWidget);

      final stepperAddFinder = find.byIcon(Icons.add);
      await tester.ensureVisible(stepperAddFinder.first);
      await tester.tap(stepperAddFinder.first);
      await tester.pumpAndSettle();
      expect(find.text('10'), findsOneWidget);
    });

    testWidgets('Validates empty menu name and empty price on submission', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      final simpanButton =
          find.widgetWithText(ElevatedButton, 'Simpan & Tambahkan Menu');
      await tester.ensureVisible(simpanButton);
      await tester.tap(simpanButton);
      await tester.pumpAndSettle();

      expect(find.text('Nama makanan / menu harus diisi!'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('menu_name_input')),
        'Menu Uji Harga',
      );
      await tester.ensureVisible(simpanButton);
      await tester.tap(simpanButton);
      await tester.pumpAndSettle();

      expect(find.text('Harga makanan / menu harus diisi!'), findsOneWidget);
    });

    testWidgets('Prevents duplicate menu names', (WidgetTester tester) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('menu_name_input')),
        'Mie Tarempa Kering',
      );
      await tester.enterText(
        find.byKey(const ValueKey('menu_price_input')),
        '25000',
      );

      final simpanButton =
          find.widgetWithText(ElevatedButton, 'Simpan & Tambahkan Menu');
      await tester.ensureVisible(simpanButton);
      await tester.tap(simpanButton);
      await tester.pumpAndSettle();

      expect(
        find.text('Menu "Mie Tarempa Kering" sudah terdaftar di mesin!'),
        findsOneWidget,
      );
    });

    testWidgets('Successfully adds a new menu item with custom operator price', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      const uniqueMenuName = 'Gulai Ikan Patin Special';
      await tester.enterText(
        find.byKey(const ValueKey('menu_name_input')),
        uniqueMenuName,
      );
      await tester.enterText(
        find.byKey(const ValueKey('menu_price_input')),
        '35000',
      );

      final simpanButton =
          find.widgetWithText(ElevatedButton, 'Simpan & Tambahkan Menu');
      await tester.ensureVisible(simpanButton);
      await tester.tap(simpanButton);
      await tester.pumpAndSettle();

      final service = OperatorProvider();
      expect(service.menus.any((m) => m.name == uniqueMenuName), isTrue);
      final added = service.menus.firstWhere((m) => m.name == uniqueMenuName);
      expect(added.price, equals(35000));
    });
  });
}
