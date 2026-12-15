import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'main_customer.dart';
import 'main_operator.dart';
import 'shared/theme/app_theme.dart';
import 'shared/utils/menu_image_helper.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await MenuImageHelper.init();
  } catch (error) {
    debugPrint('MenuImageHelper init error: $error');
  }

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const SmartHeatModeSelectorApp());
}

enum _AppLaunchMode { selector, customer, operator }

class SmartHeatModeSelectorApp extends StatefulWidget {
  const SmartHeatModeSelectorApp({super.key});

  @override
  State<SmartHeatModeSelectorApp> createState() =>
      _SmartHeatModeSelectorAppState();
}

class _SmartHeatModeSelectorAppState extends State<SmartHeatModeSelectorApp> {
  _AppLaunchMode _mode = _AppLaunchMode.selector;

  @override
  Widget build(BuildContext context) {
    if (_mode == _AppLaunchMode.customer) {
      return const CustomerApp();
    }
    if (_mode == _AppLaunchMode.operator) {
      return const OperatorApp();
    }

    return MaterialApp(
      title: 'Smart H-EAT',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.buildThemeData(),
      home: Scaffold(
        backgroundColor: AppTheme.background,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppTheme.card,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.hairline),
                    boxShadow: AppTheme.floatingShadow,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: 64,
                        child: Image.asset(
                          'assets/images/Logo-Smart-Heat-Banner-Transparent.png',
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            return const Icon(
                              Icons.local_fire_department_rounded,
                              size: 48,
                              color: AppTheme.accent,
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _mode = _AppLaunchMode.customer;
                            });
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.accent,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: Text(
                            'Customer Kiosk',
                            style: AppTheme.sans(
                              size: 15,
                              weight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 48,
                        child: OutlinedButton(
                          onPressed: () {
                            setState(() {
                              _mode = _AppLaunchMode.operator;
                            });
                          },
                          style: OutlinedButton.styleFrom(
                            backgroundColor: AppTheme.accent,
                            foregroundColor: Colors.white,
                            side: const BorderSide(
                              color: AppTheme.hairlineStrong,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: Text(
                            'Operator',
                            style: AppTheme.sans(
                              size: 15,
                              weight: FontWeight.w500,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
