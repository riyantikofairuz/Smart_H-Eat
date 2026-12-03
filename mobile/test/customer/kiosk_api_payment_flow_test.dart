import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:smart_heat/customer/models/kiosk_order_session.dart';
import 'package:smart_heat/customer/providers/cart_provider.dart';
import 'package:smart_heat/customer/screens/cart_screen.dart';
import 'package:smart_heat/customer/screens/menu_screen.dart';
import 'package:smart_heat/customer/screens/payment_screen.dart';
import 'package:smart_heat/customer/screens/product_detail_screen.dart';
import 'package:smart_heat/customer/screens/screensaver_screen.dart';
import 'package:smart_heat/customer/services/kiosk_api_service.dart';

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
    'End-to-end API flow: Catalog -> Variation Selection -> Checkout QRIS -> Polling Paid -> Screensaver',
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
                  'media_url': 'assets/images/banners/banner_1.jpg',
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
                            'assets/images/products/mie_tarempa_kering.jpg',
                        'stock': 5,
                        'is_available': true,
                        'variation_groups': [
                          {
                            'id': 101,
                            'name': 'Tingkat Kepedasan',
                            'is_required': true,
                            'options': [
                              {'id': 1, 'name': 'Sedang', 'extra_price': 0},
                              {
                                'id': 2,
                                'name': 'Ekstra Pedas',
                                'extra_price': 2000,
                              },
                            ],
                          },
                          {
                            'id': 102,
                            'name': 'Tambahan / Topping',
                            'is_required': false,
                            'options': [
                              {
                                'id': 5,
                                'name': 'Telur Dadar Rempah',
                                'extra_price': 4000,
                              },
                            ],
                          },
                        ],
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
                'queue_number': null,
                'total_amount': 31000,
                'status': 'pending',
                'remaining_seconds': 300,
                'payment': {
                  'gateway_order_id': 'ORD-20261129-TEST01',
                  'qr_url':
                      'https://api.sandbox.midtrans.com/v2/qris/test/qr-code',
                  'qr_string': '00020101021226670016COM.MIDTRANS.WWW',
                  'gross_amount': 31000,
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
                'queue_number': currentOrderStatus == 'paid' ? 'A-01' : null,
                'total_amount': 31000,
                'status': currentOrderStatus,
                'remaining_seconds': 295,
                'payment': {
                  'gateway_order_id': 'ORD-20261129-TEST01',
                  'qr_string': '00020101021226670016COM.MIDTRANS.WWW',
                  'gross_amount': 31000,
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

      final cartNotifier = CartNotifier();
      await tester.pumpWidget(
        CartProvider(
          notifier: cartNotifier,
          child: const MaterialApp(home: MenuScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mie Tarempa Kering API'), findsOneWidget);

      await tester.tap(find.text('Mie Tarempa Kering API'));
      await tester.pumpAndSettle();

      expect(find.byType(ProductDetailScreen), findsOneWidget);
      expect(find.text('Stok: 5'), findsOneWidget);

      await tester.ensureVisible(find.text('Ekstra Pedas (+Rp 2.000)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ekstra Pedas (+Rp 2.000)'));
      await tester.pump();

      await tester.ensureVisible(find.text('Telur Dadar Rempah'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Telur Dadar Rempah'));
      await tester.pump();

      expect(find.text('Rp 31.000'), findsOneWidget);

      await tester.tap(find.text('Tambah pesanan'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.shopping_cart_outlined));
      await tester.pumpAndSettle();

      expect(find.byType(CartScreen), findsOneWidget);
      expect(find.text('Rp 31.000'), findsWidgets);

      await tester.tap(find.byKey(const ValueKey('checkout_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('confirm_order_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(capturedCheckoutPayload, isNotNull);
      final sentItems = capturedCheckoutPayload!['items'] as List<dynamic>;
      expect(sentItems.first['menu_id'], 10);
      expect(sentItems.first['variation_option_ids'], containsAll([2, 5]));

      expect(find.byType(PaymentPage), findsOneWidget);
      expect(find.byType(QrImageView), findsOneWidget);
      expect(find.text('31.000'), findsOneWidget);
      expect(find.text('ORD-20261129-TEST01'), findsOneWidget);

      currentOrderStatus = 'paid';
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();

      expect(find.byKey(const ValueKey('success_status_box')), findsOneWidget);
      expect(find.text('Antrean: A-01'), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(ScreensaverScreen), findsOneWidget);
      expect(cartNotifier.items, isEmpty);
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

      final cartNotifier = CartNotifier();
      final session = KioskApiService.instance;
      expect(session, isNotNull);

      await tester.pumpWidget(
        CartProvider(
          notifier: cartNotifier,
          child: const MaterialApp(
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
