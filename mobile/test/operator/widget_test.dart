import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_heat/main_operator.dart';
import 'package:smart_heat/operator/providers/operator_provider.dart';

void main() {
  test('Smart H-EAT logo asset bundle verification', () async {
    final byteDataPng = await rootBundle.load(
      'assets/images/Logo-Smart-Heat-No-Title.png',
    );
    expect(byteDataPng.lengthInBytes, greaterThan(1000));
  });

  testWidgets(
    'Operator Mode Dashboard renders simplified KPIs without greeting or removed pills',
    (WidgetTester tester) async {
      OperatorProvider().login('kemas', 'password');

      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      expect(find.textContaining('Halo,'), findsNothing);
      expect(find.text('Mesin Aktif'), findsNothing);
      expect(find.text('Sudirman Hub'), findsNothing);
      expect(find.text('↑ +14% vs kemarin'), findsNothing);
      expect(find.text('Target: 100 Porsi'), findsNothing);
      expect(find.text('Suhu Optimal'), findsNothing);
      expect(
        find.text('Penghangat aktif stabil untuk menjaga kesegaran hidangan.'),
        findsNothing,
      );

      expect(find.text('Perlu isi ulang'), findsOneWidget);
      expect(find.text('Beberapa slot menu mulai menipis'), findsOneWidget);
      expect(find.text('Ringkasan operasional'), findsOneWidget);
      expect(find.text('Live Update'), findsOneWidget);
      expect(find.text('Total Pendapatan Hari ini'), findsOneWidget);
      expect(find.text('Porsi Terjual'), findsOneWidget);
      expect(find.text('Suhu Vending'), findsOneWidget);
      expect(find.text('60°C'), findsOneWidget);
      expect(
        find.byKey(const Key('dashboard_notification_button')),
        findsNothing,
      );
      expect(find.byKey(const Key('operator_logout_button')), findsOneWidget);
    },
  );

  testWidgets(
    'Bottom navigation switches between Dashboard, Stok, and Laporan',
    (WidgetTester tester) async {
      OperatorProvider().login('kemas', 'password');

      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Stok'));
      await tester.pumpAndSettle();

      expect(find.text('Daftar Menu Tersedia'), findsOneWidget);
      expect(find.textContaining('Semua'), findsOneWidget);
      expect(find.byKey(const Key('stock_fab_add')), findsOneWidget);
      expect(find.byKey(const Key('operator_logout_button')), findsOneWidget);

      await tester.tap(find.text('Laporan'));
      await tester.pumpAndSettle();

      expect(find.text('Laporan Penjualan'), findsOneWidget);
      expect(find.byKey(const Key('operator_logout_button')), findsOneWidget);
      expect(find.text('Hari Ini'), findsOneWidget);
      expect(find.text('Minggu Ini'), findsOneWidget);
      expect(find.text('Bulan Ini'), findsOneWidget);

      await tester.tap(find.text('Dashboard'));
      await tester.pumpAndSettle();
      expect(find.text('Ringkasan operasional'), findsOneWidget);
    },
  );

  testWidgets(
    'Speed dial pop-up opens Add Menu screen and back works seamlessly',
    (WidgetTester tester) async {
      OperatorProvider().login('kemas', 'password');

      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Stok'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('stock_fab_add')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('speed_dial_add_menu')), findsOneWidget);
      expect(find.byKey(const Key('speed_dial_add_category')), findsOneWidget);

      await tester.tap(find.byKey(const Key('speed_dial_add_menu')));
      await tester.pumpAndSettle();

      expect(find.text('Tambah Menu Baru'), findsAtLeastNWidgets(1));
      expect(find.text('Nama Makanan / Menu'), findsOneWidget);
      expect(find.text('Harga Makanan / Menu'), findsOneWidget);
      expect(find.text('Kategori Makanan'), findsOneWidget);
      expect(find.text('Pengaturan Slot Mesin'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Daftar Menu Tersedia'), findsOneWidget);
    },
  );

  testWidgets(
    'Speed dial pop-up opens Manage Categories screen and back works seamlessly',
    (WidgetTester tester) async {
      OperatorProvider().login('kemas', 'password');

      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Stok'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('stock_fab_add')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('speed_dial_add_category')));
      await tester.pumpAndSettle();

      expect(find.text('Tambah Kategori Baru'), findsAtLeastNWidgets(1));
      expect(find.text('Daftar Kategori Aktif'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Daftar Menu Tersedia'), findsOneWidget);
    },
  );

  testWidgets('Category chips filter menus dynamically in Menu & Stok screen', (
    WidgetTester tester,
  ) async {
    OperatorProvider().login('kemas', 'password');

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Stok'));
    await tester.pumpAndSettle();

    expect(find.text('Mie Tarempa Kering'), findsOneWidget);
    expect(find.text('Rp 25.000'), findsOneWidget);

    await tester.tap(find.textContaining('Semua'));
    await tester.pumpAndSettle();
    expect(find.text('Mie Tarempa Kering'), findsOneWidget);
  });
}
