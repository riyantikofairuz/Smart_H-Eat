import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_heat/operator/providers/operator_provider.dart';
import 'package:smart_heat/operator/screens/auth/operator_login_screen.dart';

void main() {
  group('OperatorLoginScreen (UC-F014 Tests)', () {
    testWidgets('Renders all elements matching SKPPL Gambar 6.6', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: OperatorLoginScreen(onLoginSuccess: () {}),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Panel Operator'), findsOneWidget);
      expect(find.text('Masuk Panel Operator'), findsOneWidget);
      expect(find.text('Masuk ke Dashboard'), findsOneWidget);
      expect(find.byKey(const Key('operator_logout_button')), findsNothing);
      expect(find.byType(TextField), findsNWidgets(2));
    });

    testWidgets('Shows error on invalid credentials according to UC-F014', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: OperatorLoginScreen(onLoginSuccess: () {}),
        ),
      );
      await tester.pumpAndSettle();

      // Enter wrong password
      final textFields = find.byType(TextField);
      await tester.enterText(textFields.at(0), 'unknown_user');
      await tester.enterText(textFields.at(1), 'wrong_pass');
      await tester.tap(find.text('Masuk ke Dashboard'));
      await tester.pumpAndSettle();

      // Verify SKPPL Skenario Alternatif error message
      expect(find.textContaining('Kredensial tidak valid'), findsOneWidget);
    });

    testWidgets('Logs in successfully with valid credentials', (tester) async {
      bool loginSuccessCalled = false;
      await tester.pumpWidget(
        MaterialApp(
          home: OperatorLoginScreen(onLoginSuccess: () {
            loginSuccessCalled = true;
          }),
        ),
      );
      await tester.pumpAndSettle();

      final textFields = find.byType(TextField);
      await tester.enterText(textFields.at(0), 'kemas');
      await tester.enterText(textFields.at(1), 'password');
      await tester.tap(find.text('Masuk ke Dashboard'));
      await tester.pumpAndSettle();

      expect(loginSuccessCalled, isTrue);
      expect(OperatorProvider().isLoggedIn, isTrue);
    });
  });
}
