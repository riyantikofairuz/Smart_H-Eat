import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'operator/screens/operator_main_screen.dart';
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
  runApp(const OperatorApp());
}

class OperatorApp extends StatelessWidget {
  const OperatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart H-EAT Operator',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.buildThemeData(),
      home: const OperatorMainScreen(),
      routes: {
        '/operator_main': (context) => const OperatorMainScreen(),
      },
    );
  }
}

typedef MyApp = OperatorApp;
