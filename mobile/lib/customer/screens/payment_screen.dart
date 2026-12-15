import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../shared/utils/app_responsive.dart';
import '../../shared/theme/app_theme.dart';
import '../models/kiosk_order_session_model.dart';
import '../services/kiosk_api_service.dart';
import '../widgets/smart_heat_header.dart';
import 'screensaver_screen.dart';

enum PaymentSimulationScenario {
  stayOnQr,
  simulateSuccess,
  simulateFailure,
}

enum PaymentState {
  pending,
  failed,
  success,
}

class PaymentPage extends StatefulWidget {
  final PaymentSimulationScenario? scenario;
  final Duration simulationDelay;
  final Duration qrTimeout;
  final Duration resultDisplayDuration;
  final int? initialTotal;
  final KioskOrderSession? orderSession;
  final Duration pollInterval;

  static PaymentSimulationScenario? globalScenario;

  const PaymentPage({
    super.key,
    this.scenario,
    this.simulationDelay = const Duration(seconds: 3),
    this.qrTimeout = const Duration(seconds: 5),
    this.resultDisplayDuration = const Duration(seconds: 3),
    this.initialTotal,
    this.orderSession,
    this.pollInterval = const Duration(seconds: 3),
  });

  static PaymentSimulationScenario get defaultScenarioFromEnvironment {
    const env = String.fromEnvironment(
      'PAYMENT_SCENARIO',
      defaultValue: 'stayOnQr',
    );
    switch (env) {
      case 'simulateSuccess':
      case 'success':
        return PaymentSimulationScenario.simulateSuccess;
      case 'simulateFailure':
      case 'failure':
        return PaymentSimulationScenario.simulateFailure;
      case 'stayOnQr':
      default:
        return PaymentSimulationScenario.stayOnQr;
    }
  }

  static String formatNominal(int amount) {
    final s = amount.toString();
    final buf = StringBuffer();
    int count = 0;
    for (int i = s.length - 1; i >= 0; i--) {
      buf.write(s[i]);
      count++;
      if (count % 3 == 0 && i != 0) {
        buf.write('.');
      }
    }
    return buf.toString().split('').reversed.join('');
  }

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

typedef PaymentScreen = PaymentPage;

class _PaymentPageState extends State<PaymentPage> {
  PaymentState _paymentState = PaymentState.pending;
  int _lockedNominal = 0;
  bool _nominalInitialized = false;
  int _remainingSeconds = 0;
  String? _queueNumber;
  bool _isPollingRequestActive = false;

  Timer? _simulationTimer;
  Timer? _autoNavigateTimer;
  Timer? _pollingTimer;
  Timer? _countdownTimer;
  bool _isNavigating = false;

  bool get _isLiveApiSession {
    return widget.orderSession != null;
  }

  PaymentSimulationScenario get _activeScenario {
    if (widget.scenario != null) {
      return widget.scenario!;
    }
    if (PaymentPage.globalScenario != null) {
      return PaymentPage.globalScenario!;
    }
    return PaymentPage.defaultScenarioFromEnvironment;
  }

  @override
  void initState() {
    super.initState();
    final session = widget.orderSession;
    if (session != null) {
      _lockedNominal = session.totalAmount;
      if (session.remainingSeconds > 0) {
        _remainingSeconds = session.remainingSeconds;
      } else {
        _remainingSeconds = 300;
      }
      _queueNumber = session.queueNumber;
      _nominalInitialized = true;
      _startLiveOrderMonitoring();
    } else if (widget.initialTotal != null) {
      _lockedNominal = widget.initialTotal!;
      _nominalInitialized = true;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_nominalInitialized) {
      _lockedNominal = 0;
      _nominalInitialized = true;
    }

    if (!_isLiveApiSession) {
      _initiateSimulationIfNeeded();
    }
  }

  void _startLiveOrderMonitoring() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _paymentState != PaymentState.pending) {
        return;
      }
      if (_remainingSeconds > 0) {
        setState(() {
          _remainingSeconds--;
        });
      }
      if (_remainingSeconds <= 0) {
        _pollOrderStatus();
      }
    });

    _pollingTimer = Timer.periodic(widget.pollInterval, (timer) {
      _pollOrderStatus();
    });
  }

  Future<void> _pollOrderStatus() async {
    if (!mounted ||
        _paymentState != PaymentState.pending ||
        _isPollingRequestActive ||
        widget.orderSession == null) {
      return;
    }

    _isPollingRequestActive = true;
    try {
      final updated = await KioskApiService.instance.fetchOrderStatus(
        widget.orderSession!.orderCode,
        sync: true,
      );

      if (!mounted || _paymentState != PaymentState.pending) {
        return;
      }

      if (updated == null) {
        if (_remainingSeconds <= 0) {
          _triggerFailure();
        }
        return;
      }

      if (updated.status == 'paid') {
        _queueNumber = updated.queueNumber;
        _triggerSuccess();
      } else if (updated.status == 'expired' ||
          updated.status == 'cancelled' ||
          updated.status == 'failed') {
        _triggerFailure();
      } else if (updated.remainingSeconds > 0) {
        setState(() {
          _remainingSeconds = updated.remainingSeconds;
        });
      }
    } finally {
      _isPollingRequestActive = false;
    }
  }

  void _initiateSimulationIfNeeded() {
    if (_paymentState != PaymentState.pending) {
      return;
    }
    if (_simulationTimer != null) {
      return;
    }

    final scenario = _activeScenario;
    if (scenario == PaymentSimulationScenario.simulateFailure) {
      _simulationTimer = Timer(widget.qrTimeout, _triggerFailure);
    } else if (scenario == PaymentSimulationScenario.simulateSuccess) {
      _simulationTimer = Timer(widget.simulationDelay, _triggerSuccess);
    }
  }

  void _cancelAllTimers() {
    _simulationTimer?.cancel();
    _simulationTimer = null;
    _autoNavigateTimer?.cancel();
    _autoNavigateTimer = null;
    _pollingTimer?.cancel();
    _pollingTimer = null;
    _countdownTimer?.cancel();
    _countdownTimer = null;
  }

  @override
  void dispose() {
    _cancelAllTimers();
    super.dispose();
  }

  void _triggerFailure() {
    if (!mounted || _paymentState != PaymentState.pending) {
      return;
    }
    _cancelAllTimers();

    setState(() {
      _paymentState = PaymentState.failed;
    });

    _autoNavigateTimer = Timer(widget.resultDisplayDuration, () {
      if (!mounted) {
        return;
      }
      _navigateToScreensaver();
    });
  }

  void _triggerSuccess() {
    if (!mounted || _paymentState != PaymentState.pending) {
      return;
    }
    _cancelAllTimers();

    setState(() {
      _paymentState = PaymentState.success;
    });

    _autoNavigateTimer = Timer(widget.resultDisplayDuration, () {
      if (!mounted) {
        return;
      }
      _navigateToScreensaver();
    });
  }

  void _handleQrTapped() {
    if (!mounted || _paymentState != PaymentState.pending) {
      return;
    }
    if (_isLiveApiSession) {
      return;
    }
    _triggerSuccess();
  }

  void _handleCancelOrder() {
    if (!mounted || _paymentState != PaymentState.pending) {
      return;
    }
    final session = widget.orderSession;
    if (session != null) {
      KioskApiService.instance.cancelOrder(session.orderCode);
    }
    _triggerFailure();
  }

  Future<void> _copyQrisForSimulator() async {
    final session = widget.orderSession;
    if (session == null) {
      return;
    }

    String textToCopy = '';
    if (session.qrUrl != null && session.qrUrl!.isNotEmpty) {
      textToCopy = session.qrUrl!;
    } else if (session.qrString != null) {
      textToCopy = session.qrString!;
    }

    if (textToCopy.isEmpty) {
      return;
    }

    await Clipboard.setData(ClipboardData(text: textToCopy));
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Data QRIS disalin untuk Midtrans Simulator',
          style: CustomerTheme.sans(
            size: 13,
            weight: FontWeight.w500,
            color: Colors.white,
          ),
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _navigateToScreensaver() {
    if (_isNavigating) {
      return;
    }
    _isNavigating = true;
    _cancelAllTimers();

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (context) {
          return const ScreensaverScreen();
        },
      ),
      (route) => false,
    );
  }

  String _formatCountdown(int totalSeconds) {
    int safe = totalSeconds;
    if (safe < 0) {
      safe = 0;
    }
    final mins = (safe ~/ 60).toString().padLeft(2, '0');
    final secs = (safe % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final isPending = _paymentState == PaymentState.pending;
    final screenResponsive = AppResponsive.of(context);

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: CustomerTheme.background,
        body: SafeArea(
          child: Column(
            children: [
              if (isPending)
                const SmartHeatHeader(
                  key: ValueKey('payment_header_bar'),
                ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final responsive = AppResponsive.fromConstraints(
                      constraints,
                      context,
                    );
                    final hPad = responsive.horizontalPadding;
                    double vPad = 20.0;
                    if (responsive.isShortHeight) {
                      vPad = 12.0;
                    }

                    return Center(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.symmetric(
                          horizontal: hPad,
                          vertical: vPad,
                        ),
                        child: _buildMainPaymentCard(responsive, constraints),
                      ),
                    );
                  },
                ),
              ),
              if (isPending) _buildBottomPanel(screenResponsive),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMainPaymentCard(
    AppResponsive responsive,
    BoxConstraints areaConstraints,
  ) {
    double maxCardWidth = 460.0;
    if (responsive.isExpanded) {
      maxCardWidth = 520.0;
    }

    final availableCardWidth = math.min(
      maxCardWidth,
      math.max(
        240.0,
        areaConstraints.maxWidth - (responsive.horizontalPadding * 2),
      ),
    );

    double innerHPad = 24.0;
    if (responsive.isCompact) {
      innerHPad = 16.0;
    }

    double innerVPad = 28.0;
    if (responsive.isShortHeight) {
      innerVPad = 16.0;
    } else if (responsive.isCompact) {
      innerVPad = 20.0;
    }

    final maxBoxByWidth = math.max(150.0, availableCardWidth - (innerHPad * 2));

    double targetQrSize = 244.0;
    if (responsive.isShortHeight) {
      targetQrSize = 188.0;
    } else if (responsive.isCompact) {
      targetQrSize = 216.0;
    } else if (responsive.isExpanded) {
      targetQrSize = 264.0;
    }

    final boxSize = math.min(targetQrSize, maxBoxByWidth);

    return Container(
      key: const ValueKey('main_payment_card'),
      constraints: BoxConstraints(maxWidth: maxCardWidth),
      decoration: BoxDecoration(
        color: CustomerTheme.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: CustomerTheme.hairline),
        boxShadow: CustomerTheme.floatingShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildNominalHeaderBanner(responsive),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: innerHPad,
              vertical: innerVPad,
            ),
            child: Center(child: _buildCardContent(responsive, boxSize)),
          ),
        ],
      ),
    );
  }

  Widget _buildNominalHeaderBanner(AppResponsive responsive) {
    final formatted = 'Rp ${PaymentPage.formatNominal(_lockedNominal)}';

    double nominalFontSize = 36.0;
    if (responsive.isShortHeight) {
      nominalFontSize = 28.0;
    } else if (responsive.isCompact) {
      nominalFontSize = 32.0;
    } else if (responsive.isExpanded) {
      nominalFontSize = 40.0;
    }

    double vPad = 20.0;
    if (responsive.isShortHeight) {
      vPad = 16.0;
    }

    return Container(
      key: const ValueKey('nominal_header_banner'),
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: vPad, horizontal: 20),
      decoration: const BoxDecoration(
        color: CustomerTheme.surfaceSubtle,
        border: Border(
          bottom: BorderSide(color: CustomerTheme.hairline, width: 1.0),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Total pembayaran QRIS',
            style: CustomerTheme.sans(
              size: 13,
              weight: FontWeight.w500,
              color: CustomerTheme.textMuted,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              formatted,
              style: CustomerTheme.display(
                size: nominalFontSize,
                weight: FontWeight.w600,
                color: CustomerTheme.textPrimary,
                letterSpacing: -0.4,
                tabular: true,
              ),
            ),
          ),
          if (_isLiveApiSession &&
              widget.orderSession!.orderCode.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              widget.orderSession!.orderCode,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: CustomerTheme.display(
                size: 12,
                weight: FontWeight.w500,
                color: CustomerTheme.textMuted,
                tabular: true,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCountdownBadge() {
    return Container(
      key: const ValueKey('payment_countdown_badge'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: CustomerTheme.accentSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: CustomerTheme.accentHairline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: CustomerTheme.accent,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'Sisa waktu bayar',
            style: CustomerTheme.sans(
              size: 13,
              weight: FontWeight.w500,
              color: CustomerTheme.textPrimary,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _formatCountdown(_remainingSeconds),
            style: CustomerTheme.display(
              size: 14,
              weight: FontWeight.w600,
              color: CustomerTheme.accent,
              tabular: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardContent(AppResponsive responsive, double boxSize) {
    switch (_paymentState) {
      case PaymentState.pending:
        return _buildQrCodeContainer(responsive, boxSize);
      case PaymentState.failed:
        return _buildFailedStatusBox(boxSize);
      case PaymentState.success:
        return _buildSuccessStatusBox(boxSize);
    }
  }

  Widget _buildQrInnerContent() {
    final session = widget.orderSession;
    if (session != null) {
      if (session.qrString != null && session.qrString!.isNotEmpty) {
        return QrImageView(
          data: session.qrString!,
          version: QrVersions.auto,
          padding: EdgeInsets.zero,
          backgroundColor: Colors.white,
        );
      }
      if (session.qrUrl != null && session.qrUrl!.isNotEmpty) {
        return Image.network(
          session.qrUrl!,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            return const _QrCodeDisplay();
          },
        );
      }
    }
    return const _QrCodeDisplay();
  }

  Widget _buildQrCodeContainer(AppResponsive responsive, double boxSize) {
    final canTap = _paymentState == PaymentState.pending && !_isLiveApiSession;
    final session = widget.orderSession;

    bool hasCopyableQris = false;
    if (session != null) {
      final hasUrl = session.qrUrl != null && session.qrUrl!.isNotEmpty;
      final hasString =
          session.qrString != null && session.qrString!.isNotEmpty;
      if (hasUrl || hasString) {
        hasCopyableQris = true;
      }
    }

    VoidCallback? onQrTap;
    if (canTap) {
      onQrTap = _handleQrTapped;
    }

    double qrPadding = 16.0;
    if (responsive.isCompact) {
      qrPadding = 12.0;
    }

    double instructionGap = 16.0;
    if (responsive.isShortHeight) {
      instructionGap = 12.0;
    }

    double instructionSize = 14.0;
    if (responsive.isCompact) {
      instructionSize = 13.0;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_isLiveApiSession) ...[
          _buildCountdownBadge(),
          SizedBox(height: instructionGap),
        ],
        Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            key: const ValueKey('qr_code_container'),
            onTap: onQrTap,
            borderRadius: BorderRadius.circular(12),
            splashColor: CustomerTheme.accent.withValues(alpha: 0.08),
            highlightColor: CustomerTheme.accent.withValues(alpha: 0.04),
            child: Ink(
              width: boxSize,
              height: boxSize,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: CustomerTheme.hairlineStrong,
                  width: 1.0,
                ),
              ),
              padding: EdgeInsets.all(qrPadding),
              child: _buildQrInnerContent(),
            ),
          ),
        ),
        SizedBox(height: instructionGap),
        Text(
          'Pindai kode QR untuk melakukan pembayaran',
          key: const ValueKey('qr_scan_instruction'),
          textAlign: TextAlign.center,
          style: CustomerTheme.sans(
            size: instructionSize,
            weight: FontWeight.w500,
            color: CustomerTheme.textSecondary,
          ),
        ),
        if (kDebugMode && hasCopyableQris) ...[
          const SizedBox(height: 8),
          TextButton.icon(
            key: const ValueKey('copy_qris_debug_button'),
            onPressed: _copyQrisForSimulator,
            icon: const Icon(Icons.copy_rounded, size: 16),
            label: Text(
              'Salin QRIS (Midtrans Simulator)',
              style: CustomerTheme.sans(
                size: 12,
                weight: FontWeight.w600,
                color: CustomerTheme.accent,
              ),
            ),
            style: TextButton.styleFrom(
              foregroundColor: CustomerTheme.accent,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildFailedStatusBox(double boxSize) {
    final statusSize = math.max(216.0, boxSize);
    return Container(
      key: const ValueKey('failed_status_box'),
      width: statusSize,
      constraints: BoxConstraints(minHeight: statusSize),
      decoration: BoxDecoration(
        color: CustomerTheme.dangerSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CustomerTheme.dangerHairline, width: 1.0),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            'Pembayaran Gagal',
            textAlign: TextAlign.center,
            style: CustomerTheme.display(
              size: 18,
              weight: FontWeight.w600,
              color: CustomerTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: CustomerTheme.danger,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(
              child: Icon(Icons.close_rounded, color: Colors.white, size: 32),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Pembayaran tidak berhasil dan sesi pesanan telah berakhir.',
            textAlign: TextAlign.center,
            style: CustomerTheme.sans(
              size: 13,
              weight: FontWeight.w400,
              color: CustomerTheme.textSecondary,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessStatusBox(double boxSize) {
    final statusSize = math.max(216.0, boxSize);
    return Container(
      key: const ValueKey('success_status_box'),
      width: statusSize,
      constraints: BoxConstraints(minHeight: statusSize),
      decoration: BoxDecoration(
        color: CustomerTheme.positiveSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CustomerTheme.positiveHairline, width: 1.0),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            'Pembayaran Berhasil',
            textAlign: TextAlign.center,
            style: CustomerTheme.display(
              size: 18,
              weight: FontWeight.w600,
              color: CustomerTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: CustomerTheme.positive,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(
              child: Icon(Icons.check_rounded, color: Colors.white, size: 32),
            ),
          ),
          if (_queueNumber != null && _queueNumber!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Antrean: $_queueNumber',
              style: CustomerTheme.display(
                size: 16,
                weight: FontWeight.w600,
                color: CustomerTheme.positive,
                tabular: true,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            'Pesanan Anda berhasil diproses dan akan segera disiapkan.',
            textAlign: TextAlign.center,
            style: CustomerTheme.sans(
              size: 13,
              weight: FontWeight.w400,
              color: CustomerTheme.textSecondary,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomPanel(AppResponsive responsive) {
    final hPad = responsive.horizontalPadding;

    double maxBtnWidth = 460.0;
    if (responsive.isExpanded) {
      maxBtnWidth = 520.0;
    }

    double vPad = 16.0;
    double btnHeight = 52.0;
    if (responsive.isCompact) {
      vPad = 12.0;
      btnHeight = 48.0;
    }

    return Container(
      key: const ValueKey('payment_bottom_panel'),
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
      decoration: const BoxDecoration(
        color: CustomerTheme.card,
        border: Border(
          top: BorderSide(color: CustomerTheme.hairline, width: 1.0),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxBtnWidth),
          child: SizedBox(
            width: double.infinity,
            height: btnHeight,
            child: OutlinedButton(
              key: const ValueKey('cancel_order_button'),
              onPressed: _handleCancelOrder,
              style: OutlinedButton.styleFrom(
                backgroundColor: CustomerTheme.surfaceRaised,
                foregroundColor: CustomerTheme.textPrimary,
                side: const BorderSide(
                  color: CustomerTheme.hairlineStrong,
                  width: 1.0,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                'Batalkan Pesanan',
                style: CustomerTheme.sans(
                  size: 15,
                  weight: FontWeight.w500,
                  color: CustomerTheme.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QrCodeDisplay extends StatelessWidget {
  const _QrCodeDisplay();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _QrPainter(), child: const SizedBox.expand());
  }
}

class _QrPainter extends CustomPainter {
  static const int _gridSize = 25;
  static final List<List<bool>> _matrix = _generateDeterministicMatrix();

  static List<List<bool>> _generateDeterministicMatrix() {
    final matrix = List.generate(
      _gridSize,
      (rowIndex) => List.generate(_gridSize, (colIndex) => false),
    );

    void drawFinderPattern(int startRow, int startCol) {
      for (int r = 0; r < 7; r++) {
        for (int c = 0; c < 7; c++) {
          final isOuter = r == 0 || r == 6 || c == 0 || c == 6;
          final isInner = r >= 2 && r <= 4 && c >= 2 && c <= 4;
          matrix[startRow + r][startCol + c] = isOuter || isInner;
        }
      }
    }

    drawFinderPattern(0, 0);
    drawFinderPattern(0, _gridSize - 7);
    drawFinderPattern(_gridSize - 7, 0);

    for (int i = 7; i < _gridSize - 7; i++) {
      final val = i.isEven;
      matrix[6][i] = val;
      matrix[i][6] = val;
    }

    const alignRow = _gridSize - 7;
    const alignCol = _gridSize - 7;
    for (int r = -2; r <= 2; r++) {
      for (int c = -2; c <= 2; c++) {
        final isBorder = r.abs() == 2 || c.abs() == 2;
        final isCenter = r == 0 && c == 0;
        matrix[alignRow + r][alignCol + c] = isBorder || isCenter;
      }
    }

    final random = math.Random(42);
    for (int r = 0; r < _gridSize; r++) {
      for (int c = 0; c < _gridSize; c++) {
        final inTopLeft = r <= 7 && c <= 7;
        final inTopRight = r <= 7 && c >= _gridSize - 8;
        final inBottomLeft = r >= _gridSize - 8 && c <= 7;
        final inTiming =
            (r == 6 && c >= 7 && c < _gridSize - 7) ||
            (c == 6 && r >= 7 && r < _gridSize - 7);
        final inAlignment =
            (r - alignRow).abs() <= 2 && (c - alignCol).abs() <= 2;

        if (inTopLeft ||
            inTopRight ||
            inBottomLeft ||
            inTiming ||
            inAlignment) {
          continue;
        }

        matrix[r][c] = random.nextBool();
      }
    }

    return matrix;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final moduleWidth = size.width / _gridSize;
    final moduleHeight = size.height / _gridSize;

    final paint = Paint()
      ..color = CustomerTheme.textPrimary
      ..style = PaintingStyle.fill;

    for (int r = 0; r < _gridSize; r++) {
      for (int c = 0; c < _gridSize; c++) {
        if (_matrix[r][c]) {
          canvas.drawRect(
            Rect.fromLTWH(
              c * moduleWidth,
              r * moduleHeight,
              moduleWidth,
              moduleHeight,
            ),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
