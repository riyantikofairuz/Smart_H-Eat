import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_heat/customer/screens/menu_screen.dart';
import 'package:smart_heat/customer/screens/payment_screen.dart';
import 'package:smart_heat/customer/screens/screensaver_screen.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    PaymentPage.globalScenario = null;
  });

  void configureTabletSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      PaymentPage.globalScenario = null;
    });
  }

  Widget createTestWidget({
    Widget? home,
    Map<String, WidgetBuilder>? routes,
  }) {
    return MaterialApp(
      home: home ?? const PaymentPage(initialTotal: 28000),
      routes: routes ?? const {},
    );
  }

  group('SCR-05 — Payment Flow Specification Tests', () {
    testWidgets(
      '1. Menu detail bottom sheet opens QR Payment page upon confirming checkout',
      (WidgetTester tester) async {
        configureTabletSize(tester);

        await tester.pumpWidget(createTestWidget(home: const MenuScreen()));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Mie Tarempa Lembab Seafood'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('buy_now_button')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('order_confirmation_dialog')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const ValueKey('confirm_order_button')));
        await tester.pumpAndSettle();

        expect(find.byType(PaymentPage), findsOneWidget);
        expect(find.byKey(const ValueKey('qr_code_container')), findsOneWidget);
        expect(find.byKey(const ValueKey('qr_scan_instruction')), findsOneWidget);
        expect(
          find.text('Pindai kode QR untuk melakukan pembayaran'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '2. QR nominal matches selected menu price with Rp prefix',
      (WidgetTester tester) async {
        configureTabletSize(tester);

        await tester.pumpWidget(createTestWidget(home: const MenuScreen()));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Mie Tarempa Kering Spesial'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('buy_now_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('confirm_order_button')));
        await tester.pumpAndSettle();

        expect(find.byType(PaymentPage), findsOneWidget);

        final bannerFinder = find.byKey(const ValueKey('nominal_header_banner'));
        expect(bannerFinder, findsOneWidget);
        expect(
          find.descendant(of: bannerFinder, matching: find.text('Rp 30.000')),
          findsOneWidget,
        );
      },
    );

    testWidgets('3. QR Payment does not display back arrow or return buttons', (
      WidgetTester tester,
    ) async {
      configureTabletSize(tester);

      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      final headerFinder = find.byKey(const ValueKey('payment_header_bar'));
      expect(headerFinder, findsOneWidget);
      expect(
        find.descendant(
          of: headerFinder,
          matching: find.byKey(const ValueKey('smart_heat_header_banner')),
        ),
        findsOneWidget,
      );

      expect(
        find.descendant(of: headerFinder, matching: find.byType(IconButton)),
        findsNothing,
      );
      expect(find.byIcon(Icons.arrow_back), findsNothing);
      expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
      expect(find.byIcon(Icons.arrow_back_ios), findsNothing);
      expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsNothing);

      final popScopeFinder = find.byType(PopScope);
      expect(popScopeFinder, findsOneWidget);
      final popScope = tester.widget<PopScope>(popScopeFinder);
      expect(popScope.canPop, isFalse);
    });

    testWidgets(
      '4. Default mode stays on QR payment indefinitely until interacted',
      (WidgetTester tester) async {
        configureTabletSize(tester);

        await tester.pumpWidget(
          createTestWidget(
            home: const PaymentPage(
              initialTotal: 28000,
              scenario: PaymentSimulationScenario.stayOnQr,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('qr_code_container')), findsOneWidget);

        await tester.pump(const Duration(seconds: 5));
        await tester.pump(const Duration(seconds: 10));
        await tester.pump(const Duration(seconds: 30));

        expect(find.byKey(const ValueKey('qr_code_container')), findsOneWidget);
        expect(find.text('Pembayaran Gagal'), findsNothing);
        expect(find.text('Pembayaran Berhasil'), findsNothing);
        expect(find.byType(PaymentPage), findsOneWidget);
      },
    );

    testWidgets(
      '5. Batalkan Pesanan opens Payment Failed, holds for 3s, and navigates to Screensaver',
      (WidgetTester tester) async {
        configureTabletSize(tester);

        await tester.pumpWidget(createTestWidget(home: const MenuScreen()));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Mie Tarempa Lembab Seafood'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('buy_now_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('confirm_order_button')));
        await tester.pumpAndSettle();

        expect(find.byType(PaymentPage), findsOneWidget);

        final cancelOrderButton = find.byKey(
          const ValueKey('cancel_order_button'),
        );
        expect(cancelOrderButton, findsOneWidget);
        expect(find.text('Batalkan Pesanan'), findsOneWidget);

        await tester.tap(cancelOrderButton);
        await tester.pump();

        expect(find.byType(MenuScreen), findsNothing);
        expect(find.byType(PaymentPage), findsOneWidget);
        expect(find.byKey(const ValueKey('failed_status_box')), findsOneWidget);
        expect(find.text('Pembayaran Gagal'), findsOneWidget);
        expect(
          find.text(
            'Pembayaran tidak berhasil dan sesi pesanan telah berakhir.',
          ),
          findsOneWidget,
        );

        expect(find.byKey(const ValueKey('cancel_order_button')), findsNothing);
        expect(find.byKey(const ValueKey('qr_code_container')), findsNothing);

        await tester.pump(const Duration(seconds: 2));
        expect(find.byType(PaymentPage), findsOneWidget);
        expect(find.text('Pembayaran Gagal'), findsOneWidget);

        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.byType(ScreensaverScreen), findsOneWidget);
        expect(find.byType(PaymentPage), findsNothing);
        expect(find.byType(MenuScreen), findsNothing);
      },
    );

    testWidgets(
      '5b. Tapping QR Code triggers Payment Success, holds for 3s, and navigates to Screensaver',
      (WidgetTester tester) async {
        configureTabletSize(tester);

        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        final qrFinder = find.byKey(const ValueKey('qr_code_container'));
        expect(qrFinder, findsOneWidget);

        await tester.tap(qrFinder);
        await tester.pump();

        expect(
          find.byKey(const ValueKey('success_status_box')),
          findsOneWidget,
        );
        expect(find.text('Pembayaran Berhasil'), findsOneWidget);

        expect(
          find.byKey(const ValueKey('payment_bottom_panel')),
          findsNothing,
        );
        expect(find.byKey(const ValueKey('qr_code_container')), findsNothing);

        await tester.pump(const Duration(seconds: 2));
        expect(find.byType(PaymentPage), findsOneWidget);

        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.byType(ScreensaverScreen), findsOneWidget);
        expect(find.byType(PaymentPage), findsNothing);
      },
    );

    testWidgets('6. Success simulation mode opens Payment Success screen', (
      WidgetTester tester,
    ) async {
      configureTabletSize(tester);

      await tester.pumpWidget(
        createTestWidget(
          home: const PaymentPage(
            initialTotal: 28000,
            scenario: PaymentSimulationScenario.simulateSuccess,
            simulationDelay: Duration(seconds: 1),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.pump(const Duration(seconds: 1));
      await tester.pump();

      expect(find.byKey(const ValueKey('success_status_box')), findsOneWidget);
      expect(find.text('Pembayaran Berhasil'), findsOneWidget);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);

      expect(find.byKey(const ValueKey('payment_header_bar')), findsNothing);
      expect(find.byKey(const ValueKey('payment_bottom_panel')), findsNothing);
      expect(find.byKey(const ValueKey('qr_code_container')), findsNothing);

      final bannerFinder = find.byKey(const ValueKey('nominal_header_banner'));
      expect(
        find.descendant(of: bannerFinder, matching: find.text('Rp 28.000')),
        findsOneWidget,
      );
    });

    testWidgets(
      '7. Success screen holds for 3 seconds then navigates to Screensaver',
      (WidgetTester tester) async {
        configureTabletSize(tester);

        await tester.pumpWidget(
          createTestWidget(
            home: const PaymentPage(
              initialTotal: 28000,
              scenario: PaymentSimulationScenario.simulateSuccess,
              simulationDelay: Duration(seconds: 1),
              resultDisplayDuration: Duration(seconds: 3),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
        expect(
          find.byKey(const ValueKey('success_status_box')),
          findsOneWidget,
        );

        await tester.pump(const Duration(seconds: 2));
        expect(find.byType(PaymentPage), findsOneWidget);

        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.byType(ScreensaverScreen), findsOneWidget);
        expect(find.byType(PaymentPage), findsNothing);
      },
    );

    testWidgets(
      '8. Failure simulation mode displays Payment Failed only after QR timeout',
      (WidgetTester tester) async {
        configureTabletSize(tester);

        await tester.pumpWidget(
          createTestWidget(
            home: const PaymentPage(
              initialTotal: 28000,
              scenario: PaymentSimulationScenario.simulateFailure,
              qrTimeout: Duration(seconds: 2),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.pump(const Duration(seconds: 1));
        expect(find.byKey(const ValueKey('qr_code_container')), findsOneWidget);
        expect(find.byKey(const ValueKey('failed_status_box')), findsNothing);

        await tester.pump(const Duration(seconds: 1));
        await tester.pump();

        expect(find.byKey(const ValueKey('failed_status_box')), findsOneWidget);
        expect(find.text('Pembayaran Gagal'), findsOneWidget);
        expect(find.byIcon(Icons.close_rounded), findsOneWidget);

        final bannerFinder = find.byKey(
          const ValueKey('nominal_header_banner'),
        );
        expect(
          find.descendant(of: bannerFinder, matching: find.text('Rp 28.000')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '9. Failed screen holds for 3 seconds then navigates to Screensaver',
      (WidgetTester tester) async {
        configureTabletSize(tester);

        await tester.pumpWidget(
          createTestWidget(
            home: const PaymentPage(
              initialTotal: 28000,
              scenario: PaymentSimulationScenario.simulateFailure,
              qrTimeout: Duration(seconds: 1),
              resultDisplayDuration: Duration(seconds: 3),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
        expect(find.byKey(const ValueKey('failed_status_box')), findsOneWidget);

        await tester.pump(const Duration(seconds: 2));
        expect(find.byType(PaymentPage), findsOneWidget);

        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.byType(ScreensaverScreen), findsOneWidget);
        expect(find.byType(PaymentPage), findsNothing);
      },
    );

    testWidgets(
      '10. Cancellation cancels all pending simulation timers and prevents late navigation',
      (WidgetTester tester) async {
        configureTabletSize(tester);

        await tester.pumpWidget(
          createTestWidget(
            home: const PaymentPage(
              initialTotal: 28000,
              scenario: PaymentSimulationScenario.simulateSuccess,
              simulationDelay: Duration(seconds: 5),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.pump(const Duration(seconds: 1));
        await tester.tap(find.byKey(const ValueKey('cancel_order_button')));
        await tester.pump();

        expect(find.byKey(const ValueKey('failed_status_box')), findsOneWidget);

        await tester.pump(const Duration(seconds: 3));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.byType(ScreensaverScreen), findsOneWidget);

        await tester.pump(const Duration(seconds: 10));
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.byType(ScreensaverScreen), findsOneWidget);
        expect(find.text('Pembayaran Berhasil'), findsNothing);
      },
    );

    testWidgets(
      '11. No double navigation or duplicate payment triggers occur',
      (WidgetTester tester) async {
        configureTabletSize(tester);

        await tester.pumpWidget(
          createTestWidget(
            home: const PaymentPage(
              initialTotal: 28000,
              scenario: PaymentSimulationScenario.simulateSuccess,
              simulationDelay: Duration(seconds: 1),
              resultDisplayDuration: Duration(seconds: 1),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.byType(ScreensaverScreen), findsOneWidget);

        await tester.pump(const Duration(seconds: 5));
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.byType(ScreensaverScreen), findsOneWidget);
      },
    );

    testWidgets(
      '12. Pressing Batalkan Pesanan then tapping QR does not trigger success or dual flow',
      (WidgetTester tester) async {
        configureTabletSize(tester);

        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('cancel_order_button')));
        await tester.pump();

        expect(find.byKey(const ValueKey('failed_status_box')), findsOneWidget);
        expect(find.byKey(const ValueKey('qr_code_container')), findsNothing);

        await tester.tap(find.byKey(const ValueKey('failed_status_box')));
        await tester.pump(const Duration(seconds: 1));

        expect(find.text('Pembayaran Berhasil'), findsNothing);
        expect(find.text('Pembayaran Gagal'), findsOneWidget);

        await tester.pump(const Duration(seconds: 2));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.byType(ScreensaverScreen), findsOneWidget);
      },
    );

    testWidgets(
      '13. Tapping QR then pressing cancel does not trigger failure or dual flow',
      (WidgetTester tester) async {
        configureTabletSize(tester);

        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('qr_code_container')));
        await tester.pump();

        expect(
          find.byKey(const ValueKey('success_status_box')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('cancel_order_button')), findsNothing);

        await tester.tap(find.byKey(const ValueKey('success_status_box')));
        await tester.pump(const Duration(seconds: 1));

        expect(find.text('Pembayaran Gagal'), findsNothing);
        expect(find.text('Pembayaran Berhasil'), findsOneWidget);

        await tester.pump(const Duration(seconds: 2));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.byType(ScreensaverScreen), findsOneWidget);
      },
    );

    testWidgets(
      '14. Repeated taps on Batalkan Pesanan trigger only a single timer and single navigation',
      (WidgetTester tester) async {
        configureTabletSize(tester);

        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        final button = find.byKey(const ValueKey('cancel_order_button'));
        await tester.tap(button);
        await tester.tap(button);
        await tester.tap(button);
        await tester.pump();

        expect(find.byKey(const ValueKey('failed_status_box')), findsOneWidget);

        await tester.pump(const Duration(seconds: 3));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.byType(ScreensaverScreen), findsOneWidget);

        await tester.pump(const Duration(seconds: 5));
        expect(find.byType(ScreensaverScreen), findsOneWidget);
      },
    );

    testWidgets(
      '15. Repeated taps on QR Code trigger only a single timer and single navigation',
      (WidgetTester tester) async {
        configureTabletSize(tester);

        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        final qrFinder = find.byKey(const ValueKey('qr_code_container'));
        await tester.tap(qrFinder);
        await tester.tap(qrFinder);
        await tester.tap(qrFinder);
        await tester.pump();

        expect(
          find.byKey(const ValueKey('success_status_box')),
          findsOneWidget,
        );

        await tester.pump(const Duration(seconds: 3));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.byType(ScreensaverScreen), findsOneWidget);

        await tester.pump(const Duration(seconds: 5));
        expect(find.byType(ScreensaverScreen), findsOneWidget);
      },
    );

    testWidgets(
      '16. QR timeout timer cannot overwrite simulated success triggered by tapping QR code',
      (WidgetTester tester) async {
        configureTabletSize(tester);

        await tester.pumpWidget(
          createTestWidget(
            home: const PaymentPage(
              initialTotal: 28000,
              scenario: PaymentSimulationScenario.simulateFailure,
              qrTimeout: Duration(seconds: 2),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.pump(const Duration(seconds: 1));
        await tester.tap(find.byKey(const ValueKey('qr_code_container')));
        await tester.pump();

        expect(
          find.byKey(const ValueKey('success_status_box')),
          findsOneWidget,
        );

        await tester.pump(const Duration(seconds: 2));
        expect(find.text('Pembayaran Berhasil'), findsOneWidget);
        expect(find.byKey(const ValueKey('failed_status_box')), findsNothing);

        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.byType(ScreensaverScreen), findsOneWidget);
      },
    );

    test(
      'formatNominal formats integers with dot separator and without Rp',
      () {
        expect(PaymentPage.formatNominal(0), '0');
        expect(PaymentPage.formatNominal(500), '500');
        expect(PaymentPage.formatNominal(4000), '4.000');
        expect(PaymentPage.formatNominal(28000), '28.000');
        expect(PaymentPage.formatNominal(50000), '50.000');
        expect(PaymentPage.formatNominal(112000), '112.000');
        expect(PaymentPage.formatNominal(1500000), '1.500.000');
      },
    );

    testWidgets(
      'Disposing PaymentPage cancels all pending timers without error',
      (WidgetTester tester) async {
        configureTabletSize(tester);

        await tester.pumpWidget(
          createTestWidget(
            home: const PaymentPage(
              initialTotal: 28000,
              scenario: PaymentSimulationScenario.simulateSuccess,
              simulationDelay: Duration(seconds: 10),
            ),
          ),
        );
        await tester.pump();

        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: Text('Disposed'))),
        );
        await tester.pumpAndSettle();

        expect(find.text('Disposed'), findsOneWidget);
        expect(find.byType(PaymentPage), findsNothing);
      },
    );
  });
}
