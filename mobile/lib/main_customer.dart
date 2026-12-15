import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'customer/screens/screensaver_screen.dart';
import 'shared/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  runApp(const CustomerApp());
}

class CustomerApp extends StatelessWidget {
  const CustomerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart H-EAT',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.buildThemeData(),
      home: const ScreensaverScreen(),
    );
  }
}
