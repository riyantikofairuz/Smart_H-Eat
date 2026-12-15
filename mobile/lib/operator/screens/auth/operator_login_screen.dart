import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../shared/theme/app_theme.dart';
import '../../../shared/utils/app_responsive.dart';
import '../../providers/operator_provider.dart';
import '../../widgets/operator_header.dart';

class OperatorLoginScreen extends StatefulWidget {
  final VoidCallback onLoginSuccess;

  const OperatorLoginScreen({
    super.key,
    required this.onLoginSuccess,
  });

  @override
  State<OperatorLoginScreen> createState() => _OperatorLoginScreenState();
}

class _OperatorLoginScreenState extends State<OperatorLoginScreen> {
  final OperatorProvider _service = OperatorProvider();
  final TextEditingController _usernameController =
      TextEditingController(text: 'kemas');
  final TextEditingController _passwordController =
      TextEditingController(text: 'password123');

  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text.trim();

    setState(() {
      _errorMessage = null;
    });

    if (username.isEmpty || password.isEmpty) {
      setState(() {
        _errorMessage = 'Username dan kata sandi wajib diisi';
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final success = await _service.login(username, password);

    if (!mounted) {
      return;
    }

    setState(() {
      _isLoading = false;
    });

    if (success) {
      widget.onLoginSuccess();
    } else {
      setState(() {
        _errorMessage =
            'Kredensial tidak valid. Periksa kembali username dan kata sandi.';
      });
    }
  }

  Widget _buildLoginButtonChild() {
    if (_isLoading) {
      return const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: Colors.white,
        ),
      );
    }

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Masuk ke Dashboard',
            style: AppTheme.sans(
              size: 15,
              weight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 8),
          const Icon(
            Icons.arrow_forward_rounded,
            size: 18,
            color: Colors.white,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final responsive = AppResponsive.fromConstraints(
              constraints,
              context,
            );
            final isCompact = responsive.isCompact;
            final isShort = constraints.maxHeight < 680;
            final hPad = responsive.horizontalPadding;

            double minHeight = 0.0;
            if (constraints.maxHeight.isFinite) {
              minHeight = math.max(0.0, constraints.maxHeight - 32);
            }

            double cardPadH = 28.0;
            if (isCompact) {
              cardPadH = 20.0;
            }

            double cardPadV = 28.0;
            if (isCompact || isShort) {
              cardPadV = 20.0;
            }

            IconData visibilityIcon = Icons.visibility_outlined;
            if (_obscurePassword) {
              visibilityIcon = Icons.visibility_off_outlined;
            }

            VoidCallback? onSubmitButton;
            if (!_isLoading) {
              onSubmitButton = _handleLogin;
            }

            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 16),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: AppResponsive.maxContentWidth,
                    minHeight: minHeight,
                  ),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const OperatorHeader(showLogoutButton: false),
                        const Spacer(),
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 420),
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: cardPadH,
                                vertical: cardPadV,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.card,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: AppTheme.hairline),
                                boxShadow: AppTheme.floatingShadow,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    'Masuk Panel Operator',
                                    style: AppTheme.display(
                                      size: 22,
                                      weight: FontWeight.w600,
                                      color: AppTheme.textPrimary,
                                      height: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Kelola stok slot makanan, harga menu, dan laporan penjualan mesin.',
                                    style: AppTheme.sans(
                                      size: 13,
                                      weight: FontWeight.w400,
                                      color: AppTheme.textSecondary,
                                      height: 1.45,
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  Text(
                                    'Username',
                                    style: AppTheme.sans(
                                      size: 13,
                                      weight: FontWeight.w500,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    decoration: BoxDecoration(
                                      color: AppTheme.surfaceSubtle,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: AppTheme.hairlineStrong,
                                      ),
                                    ),
                                    child: TextField(
                                      controller: _usernameController,
                                      textInputAction: TextInputAction.next,
                                      style: AppTheme.sans(
                                        size: 14,
                                        weight: FontWeight.w500,
                                        color: AppTheme.textPrimary,
                                      ),
                                      decoration: InputDecoration(
                                        hintText: 'Masukkan username operator',
                                        hintStyle: AppTheme.sans(
                                          size: 14,
                                          color: AppTheme.textMuted,
                                        ),
                                        prefixIcon: const Icon(
                                          Icons.person_outline_rounded,
                                          size: 18,
                                          color: AppTheme.textMuted,
                                        ),
                                        border: InputBorder.none,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 12,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Kata sandi',
                                    style: AppTheme.sans(
                                      size: 13,
                                      weight: FontWeight.w500,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    decoration: BoxDecoration(
                                      color: AppTheme.surfaceSubtle,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: AppTheme.hairlineStrong,
                                      ),
                                    ),
                                    child: TextField(
                                      controller: _passwordController,
                                      obscureText: _obscurePassword,
                                      textInputAction: TextInputAction.done,
                                      onSubmitted: (value) {
                                        _handleLogin();
                                      },
                                      style: AppTheme.sans(
                                        size: 14,
                                        weight: FontWeight.w500,
                                        color: AppTheme.textPrimary,
                                      ),
                                      decoration: InputDecoration(
                                        hintText: 'Masukkan kata sandi',
                                        hintStyle: AppTheme.sans(
                                          size: 14,
                                          color: AppTheme.textMuted,
                                        ),
                                        prefixIcon: const Icon(
                                          Icons.lock_outline_rounded,
                                          size: 18,
                                          color: AppTheme.textMuted,
                                        ),
                                        suffixIcon: IconButton(
                                          icon: Icon(
                                            visibilityIcon,
                                            color: AppTheme.textMuted,
                                            size: 18,
                                          ),
                                          onPressed: () {
                                            setState(() {
                                              _obscurePassword =
                                                  !_obscurePassword;
                                            });
                                          },
                                        ),
                                        border: InputBorder.none,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 12,
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (_errorMessage != null) ...[
                                    const SizedBox(height: 12),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppTheme.dangerSoft,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: AppTheme.dangerHairline,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.error_outline_rounded,
                                            color: AppTheme.danger,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              _errorMessage!,
                                              style: AppTheme.sans(
                                                size: 12,
                                                weight: FontWeight.w500,
                                                color: AppTheme.danger,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 20),
                                  SizedBox(
                                    width: double.infinity,
                                    height: 48,
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppTheme.accent,
                                        foregroundColor: Colors.white,
                                        disabledBackgroundColor:
                                            AppTheme.surfaceRaised,
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                      onPressed: onSubmitButton,
                                      child: _buildLoginButtonChild(),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const Spacer(),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
