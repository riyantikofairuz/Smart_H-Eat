import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:smart_heat/customer/models/kiosk_order_session_model.dart';
import 'package:smart_heat/customer/screens/menu_screen.dart';
import 'package:smart_heat/customer/screens/payment_screen.dart';
import 'package:smart_heat/customer/screens/screensaver_screen.dart';
import 'package:smart_heat/customer/services/kiosk_api_service.dart';
import 'package:smart_heat/customer/widgets/product_detail_sheet.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    KioskApiService.overrideInstance = null;
  });

  tearDown(() {
    KioskApiService.overrideInstance = null;
  });

  void configureTabletSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  testWidgets(
    'End-to-end API flow: Catalog -> Detail Bottom Sheet -> Confirm -> Direct Checkout QRIS -> Polling Paid -> Screensaver',
    (WidgetTester tester) async {
      configureTabletSize(tester);

      String currentOrderStatus = 'pending';
      Map<String, dynamic>? capturedCheckoutPayload;

      final mockClient = MockClient((http.Request request) async {
        final path = request.url.path;

        if (path.endsWith('/promotions')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                {
                  'id': 1,
                  'title': 'Promo Banner API',
                  'media_type': 'image',
                  'media_url': 'assets/images/menu/nasi-goreng.jpg',
                },
              ],
            }),
            200,
          );
        }

        if (path.endsWith('/catalog')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'categories': [
                  {
                    'id': 1,
                    'name': 'Mie Tarempa Kering',
                    'menus': [
                      {
                        'id': 10,
                        'category_id': 1,
                        'name': 'Mie Tarempa Kering API',
                        'description': 'Menu langsung dari backend Laravel',
                        'price': 25000,
                        'image_url':
                            'assets/images/menu/mie-ayam.jpg',
                        'stock': 5,
                        'is_available': true,
                      },
                    ],
                  },
                ],
              },
            }),
            200,
          );
        }

        if (path.endsWith('/orders/checkout') && request.method == 'POST') {
          capturedCheckoutPayload =
              jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'order_id': 77,
                'order_code': 'ORD-20261129-TEST01',
                'menu_id': 10,
                'menu_name': 'Mie Tarempa Kering API',
                'queue_number': null,
                'total_amount': 25000,
                'status': 'pending',
                'remaining_seconds': 300,
                'payment': {
                  'gateway_order_id': 'ORD-20261129-TEST01',
                  'qr_url':
                      'https://api.sandbox.midtrans.com/v2/qris/test/qr-code',
                  'qr_string': '00020101021226670016COM.MIDTRANS.WWW',
                  'gross_amount': 25000,
                  'status': 'pending',
                },
              },
            }),
            201,
          );
        }

        if (path.contains('/orders/ORD-20261129-TEST01/status')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'order_id': 77,
                'order_code': 'ORD-20261129-TEST01',
                'menu_id': 10,
                'menu_name': 'Mie Tarempa Kering API',
                'queue_number': currentOrderStatus == 'paid' ? 'A-01' : null,
                'total_amount': 25000,
                'status': currentOrderStatus,
                'remaining_seconds': 295,
                'payment': {
                  'gateway_order_id': 'ORD-20261129-TEST01',
                  'qr_string': '00020101021226670016COM.MIDTRANS.WWW',
                  'gross_amount': 25000,
                  'status': currentOrderStatus,
                },
              },
            }),
            200,
          );
        }

        return http.Response('Not Found', 404);
      });

      KioskApiService.overrideInstance = KioskApiService(
        client: mockClient,
        baseUrl: 'http://localhost:8000/api/v1',
      );

      await tester.pumpWidget(const MaterialApp(home: MenuScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Mie Tarempa Kering API'), findsOneWidget);

      await tester.tap(find.text('Mie Tarempa Kering API'));
      await tester.pumpAndSettle();

      expect(find.byType(ProductDetailSheet), findsOneWidget);
      expect(find.text('Sisa Stok'), findsOneWidget);
      expect(find.text('5 Porsi'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('buy_now_button')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('order_confirmation_dialog')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('confirm_order_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(capturedCheckoutPayload, isNotNull);
      expect(capturedCheckoutPayload!['menu_id'], 10);
      expect(capturedCheckoutPayload!.containsKey('items'), isFalse);

      expect(find.byType(PaymentPage), findsOneWidget);
      expect(find.byType(QrImageView), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('main_payment_card')),
          matching: find.byKey(const ValueKey('payment_countdown_badge')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('nominal_header_banner')),
          matching: find.text('Rp 25.000'),
        ),
        findsOneWidget,
      );
      expect(find.text('ORD-20261129-TEST01'), findsOneWidget);

      currentOrderStatus = 'paid';
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();

      expect(find.byKey(const ValueKey('success_status_box')), findsOneWidget);
      expect(find.text('Antrean: A-01'), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(ScreensaverScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Cancelling live API order sends POST /cancel to backend',
    (WidgetTester tester) async {
      configureTabletSize(tester);

      bool cancelEndpointCalled = false;

      final mockClient = MockClient((http.Request request) async {
        if (request.url.path.endsWith('/orders/ORD-CANCEL-99/cancel') &&
            request.method == 'POST') {
          cancelEndpointCalled = true;
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'order_id': 99,
                'order_code': 'ORD-CANCEL-99',
                'total_amount': 25000,
                'status': 'cancelled',
                'remaining_seconds': 0,
              },
            }),
            200,
          );
        }
        return http.Response(jsonEncode({'success': false}), 404);
      });

      KioskApiService.overrideInstance = KioskApiService(
        client: mockClient,
        baseUrl: 'http://localhost:8000/api/v1',
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: PaymentPage(
            orderSession: KioskOrderSession(
              orderId: 99,
              orderCode: 'ORD-CANCEL-99',
              totalAmount: 25000,
              status: 'pending',
              remainingSeconds: 300,
              qrString: '00020101021226670016COM.MIDTRANS.WWW',
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.byKey(const ValueKey('cancel_order_button')));
      await tester.pump();

      expect(cancelEndpointCalled, isTrue);
      expect(find.byKey(const ValueKey('failed_status_box')), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(ScreensaverScreen), findsOneWidget);
    },
  );
}
