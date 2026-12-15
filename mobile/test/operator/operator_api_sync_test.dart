import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_heat/operator/services/operator_api_service.dart';
import 'package:smart_heat/operator/providers/operator_provider.dart';
import 'package:smart_heat/operator/screens/operator_main_screen.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    OperatorApiService.overrideInstance = null;
    OperatorProvider().logout();
  });

  tearDown(() {
    OperatorProvider().logout();
    OperatorApiService.overrideInstance = null;
  });

  testWidgets(
    'Operator logs in via Sanctum API and displays live sales and menu stock from server',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final mockClient = MockClient((http.Request request) async {
        final path = request.url.path;

        if (path.endsWith('/operator/login') && request.method == 'POST') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 1,
                'operator_id': 1,
                'name': 'Pak Kemas Live',
                'username': 'kemas',
                'role': 'Operator Lapangan & Mesin',
                'token': 'sanctum_test_token_123',
              },
            }),
            200,
          );
        }

        if (path.endsWith('/operator/categories')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                {'id': 1, 'category_id': 1, 'name': 'Mie Tarempa Kering', 'order': 0},
              ],
            }),
            200,
          );
        }

        if (path.endsWith('/operator/menus')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                {
                  'id': 1,
                  'menu_id': 1,
                  'category_id': 1,
                  'category_name': 'Mie Tarempa Kering',
                  'name': 'Mie Tarempa Kering Live DB',
                  'price': 25000,
                  'image_url': 'assets/images/menu/mie-ayam.jpg',
                  'stock': 2,
                  'min_stock_threshold': 2,
                  'is_active': true,
                },
              ],
            }),
            200,
          );
        }

        if (path.endsWith('/operator/restock-logs')) {
          return http.Response(jsonEncode({'success': true, 'data': []}), 200);
        }

        if (path.endsWith('/operator/orders')) {
          return http.Response(jsonEncode({'success': true, 'data': []}), 200);
        }

        if (path.endsWith('/operator/reports/sales')) {
          final period = request.url.queryParameters['period'] ?? 'daily';
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'period': period,
                'total_revenue': 62000,
                'total_revenue_display': 'Rp 62.000',
                'total_portions': 2,
                'peak_summary': 'Puncak: 12:00 (2 Porsi)',
                'daily_trends': [
                  {'day_name': '12:00', 'count': 2, 'is_peak': true},
                ],
                'menu_sales': [
                  {
                    'menu_name': 'Mie Tarempa Kering Live DB',
                    'portions_sold': 2,
                    'total_revenue': 62000,
                  },
                ],
              },
            }),
            200,
          );
        }

        if (path.endsWith('/operator/logout')) {
          return http.Response(jsonEncode({'success': true}), 200);
        }

        return http.Response('Not Found', 404);
      });

      OperatorApiService.overrideInstance = OperatorApiService(
        client: mockClient,
        baseUrl: 'http://localhost:8000/api/v1',
      );

      await tester.pumpWidget(
        const MaterialApp(home: OperatorMainScreen()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Masuk ke Dashboard'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(OperatorProvider().isApiConnected, isTrue);
      expect(find.text('Ringkasan operasional'), findsOneWidget);
      expect(find.text('Rp 62.000'), findsOneWidget);
      expect(find.text('2 Porsi'), findsOneWidget);
      expect(find.text('1 Slot Menipis'), findsOneWidget);
    },
  );
}
