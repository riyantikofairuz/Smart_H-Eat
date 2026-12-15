import 'package:flutter/material.dart';
import '../providers/operator_provider.dart';
import 'auth/operator_login_screen.dart';
import 'dashboard/operator_dashboard_screen.dart';
import 'menu/menu_list_screen.dart';
import 'report/sales_report_screen.dart';

class OperatorMainScreen extends StatefulWidget {
  const OperatorMainScreen({super.key});

  @override
  State<OperatorMainScreen> createState() => _OperatorMainScreenState();
}

class _OperatorMainScreenState extends State<OperatorMainScreen> {
  final OperatorProvider _service = OperatorProvider();
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _service.addListener(_onServiceUpdate);
  }

  @override
  void dispose() {
    _service.removeListener(_onServiceUpdate);
    super.dispose();
  }

  void _onServiceUpdate() {
    if (mounted) setState(() {});
  }

  void _onTabSelected(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_service.isLoggedIn) {
      return OperatorLoginScreen(
        onLoginSuccess: () {
          setState(() {
            _currentIndex = 0;
          });
        },
      );
    }

    switch (_currentIndex) {
      case 0:
        return OperatorDashboardScreen(onNavigateTab: _onTabSelected);
      case 1:
        return MenuListScreen(onNavigateTab: _onTabSelected);
      case 2:
        return SalesReportScreen(onNavigateTab: _onTabSelected);
      default:
        return MenuListScreen(onNavigateTab: _onTabSelected);
    }
  }
}
