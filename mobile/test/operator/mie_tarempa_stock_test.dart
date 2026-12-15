import 'package:flutter_test/flutter_test.dart';
import 'package:smart_heat/operator/providers/operator_provider.dart';

void main() {
  group('Smart H-EAT Mie Tarempa & Stock 10 Rules', () {
    late OperatorProvider service;

    setUp(() {
      service = OperatorProvider();
    });

    test('Has exactly 5 Mie Tarempa categories', () {
      final categoryNames = service.categories.map((c) => c.name).toList();
      expect(categoryNames, [
        'Mie Tarempa Kering',
        'Mie Tarempa Basah',
        'Mie Tarempa Lembab',
        'Mie Tarempa Goreng',
        'Mie Tarempa Rebus',
      ]);
    });

    test('Initial stock and slot capacity for every menu is 10 portions', () {
      expect(service.menus.length, 5);
      for (final menu in service.menus) {
        expect(menu.stock, 10, reason: '${menu.name} must have initial stock of 10');
        expect(menu.slotCapacity, 10, reason: '${menu.name} must have slot capacity of 10');
        expect(menu.imageUrl, isNotEmpty, reason: '${menu.name} must have an image');
      }
    });

    test('Stocks are managed separately and each order decrements stock by 1', () {
      expect(service.getMenuById(1)!.stock, 10);
      expect(service.getMenuById(2)!.stock, 10);

      for (int i = 0; i < 3; i++) {
        expect(service.placeOrder(menuId: 1), isTrue);
      }

      expect(service.getMenuById(1)!.stock, 7);
      expect(service.getMenuById(2)!.stock, 10);
    });

    test('Stock cannot be decremented below 0 and orders blocked when 0', () {
      for (int i = 0; i < 7; i++) {
        expect(service.placeOrder(menuId: 1), isTrue);
      }
      expect(service.getMenuById(1)!.stock, 0);

      final blocked = service.placeOrder(menuId: 1);
      expect(blocked, isFalse);
      expect(service.getMenuById(1)!.stock, 0);
    });

    test('Restock cannot exceed 10 portions', () {
      service.restockMenu(1, 8);
      expect(service.getMenuById(1)!.stock, 8);

      service.restockMenu(1, 5);
      expect(service.getMenuById(1)!.stock, 10);
    });

    test('updateMenu clamps stock strictly between 0 and 10', () {
      final menu = service.getMenuById(2)!;

      service.updateMenu(menu.copyWith(stock: 25));
      expect(service.getMenuById(2)!.stock, 10);

      service.updateMenu(menu.copyWith(stock: -5));
      expect(service.getMenuById(2)!.stock, 0);
    });
  });
}
