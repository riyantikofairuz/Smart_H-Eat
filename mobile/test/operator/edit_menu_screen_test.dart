import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_heat/operator/providers/operator_provider.dart';
import 'package:smart_heat/operator/screens/menu/edit_menu_screen.dart';

void main() {
  Widget createTestWidget({int? menuId}) {
    return MaterialApp(
      home: EditMenuScreen(menuId: menuId),
    );
  }

  group('EditMenuScreen Tests', () {
    testWidgets('Renders pre-filled menu name and price input', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createTestWidget(menuId: 1));
      await tester.pumpAndSettle();

      expect(find.text('Panel Operator'), findsOneWidget);
      expect(find.byKey(const Key('operator_logout_button')), findsOneWidget);
      expect(find.text('Edit Menu'), findsOneWidget);

      expect(find.text('Foto Makanan'), findsOneWidget);
      expect(find.text('Nama Makanan / Menu'), findsOneWidget);
      expect(find.text('Harga Makanan / Menu'), findsOneWidget);
      expect(find.text('Kategori Makanan'), findsOneWidget);

      final nameField = tester.widget<TextField>(
        find.byKey(const ValueKey('menu_name_input')),
      );
      expect(nameField.controller?.text, equals('Mie Tarempa Kering'));

      final priceField = tester.widget<TextField>(
        find.byKey(const ValueKey('menu_price_input')),
      );
      expect(priceField.controller?.text, equals('25000'));

      expect(find.text('Pengaturan Slot Mesin'), findsOneWidget);
      expect(find.text('Simpan Menu'), findsOneWidget);
    });

    testWidgets('Validates empty menu name and empty price on save', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createTestWidget(menuId: 1));
      await tester.pumpAndSettle();

      final nameField = find.byKey(const ValueKey('menu_name_input'));
      await tester.enterText(nameField, '');

      final simpanButton = find.widgetWithText(ElevatedButton, 'Simpan Menu');
      await tester.ensureVisible(simpanButton);
      await tester.tap(simpanButton);
      await tester.pumpAndSettle();

      expect(
        find.text('Nama makanan / menu tidak boleh kosong!'),
        findsOneWidget,
      );

      await tester.enterText(nameField, 'Mie Tarempa Kering');
      await tester.enterText(
        find.byKey(const ValueKey('menu_price_input')),
        '',
      );
      await tester.ensureVisible(simpanButton);
      await tester.tap(simpanButton);
      await tester.pumpAndSettle();

      expect(
        find.text('Harga makanan / menu tidak boleh kosong!'),
        findsOneWidget,
      );
    });

    testWidgets('Prevents duplicate menu names with other menus', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createTestWidget(menuId: 2));
      await tester.pumpAndSettle();

      final nameField = find.byKey(const ValueKey('menu_name_input'));
      await tester.enterText(nameField, 'Mie Tarempa Kering');

      final simpanButton = find.widgetWithText(ElevatedButton, 'Simpan Menu');
      await tester.ensureVisible(simpanButton);
      await tester.tap(simpanButton);
      await tester.pumpAndSettle();

      expect(
        find.text('Menu "Mie Tarempa Kering" sudah digunakan oleh menu lain!'),
        findsOneWidget,
      );
    });

    testWidgets('Successfully updates menu name and price in OperatorProvider', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createTestWidget(menuId: 1));
      await tester.pumpAndSettle();

      const updatedName = 'Rendang Sapi Spesial Padang';
      await tester.enterText(
        find.byKey(const ValueKey('menu_name_input')),
        updatedName,
      );
      await tester.enterText(
        find.byKey(const ValueKey('menu_price_input')),
        '32000',
      );

      final simpanButton = find.widgetWithText(ElevatedButton, 'Simpan Menu');
      await tester.ensureVisible(simpanButton);
      await tester.tap(simpanButton);
      await tester.pumpAndSettle();

      final service = OperatorProvider();
      final updatedMenu = service.getMenuById(1);
      expect(updatedMenu, isNotNull);
      expect(updatedMenu!.name, equals(updatedName));
      expect(updatedMenu.price, equals(32000));
    });
  });
}
