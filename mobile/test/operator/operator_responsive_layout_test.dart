import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_heat/operator/providers/operator_provider.dart';
import 'package:smart_heat/operator/screens/auth/operator_login_screen.dart';
import 'package:smart_heat/operator/screens/category/add_category_screen.dart';
import 'package:smart_heat/operator/screens/dashboard/operator_dashboard_screen.dart';
import 'package:smart_heat/operator/screens/menu/add_menu_screen.dart';
import 'package:smart_heat/operator/screens/menu/edit_menu_screen.dart';
import 'package:smart_heat/operator/screens/menu/menu_list_screen.dart';
import 'package:smart_heat/operator/screens/report/sales_report_screen.dart';

void main() {
  void setViewport(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Future<void> verifyAllOperatorScreensAtSize(
    WidgetTester tester,
    Size viewport,
  ) async {
    setViewport(tester, viewport);
    OperatorProvider().login('kemas', 'password');

    final screens = <Widget>[
      OperatorLoginScreen(onLoginSuccess: () {}),
      const OperatorDashboardScreen(),
      const MenuListScreen(),
      const AddMenuScreen(),
      const EditMenuScreen(menuId: 1),
      const AddCategoryScreen(),
      const SalesReportScreen(),
    ];

    for (final screen in screens) {
      await tester.pumpWidget(MaterialApp(home: screen));
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: '${screen.runtimeType} overflowed at $viewport',
      );
    }
  }

  testWidgets(
    'All Operator screens render without overflow on compact 320x640 phone',
    (WidgetTester tester) async {
      await verifyAllOperatorScreensAtSize(tester, const Size(320, 640));
    },
  );

  testWidgets(
    'All Operator screens render without overflow on large 1080x1920 tablet/kiosk',
    (WidgetTester tester) async {
      await verifyAllOperatorScreensAtSize(tester, const Size(1080, 1920));
    },
  );
}
