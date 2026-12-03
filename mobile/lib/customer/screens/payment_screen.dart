import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/kiosk_order_session.dart';
import '../providers/cart_provider.dart';
import '../services/kiosk_api_service.dart';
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
  static const Color _brandPrimary = Color(0xFFAB2F00);
  static const Color _bannerGradientStart = Color(0xFF8B2500);
  static const Color _bannerGradientEnd = Color(0xFFFF6D00);
  static const Color _scaffoldBg = Color(0xFFF7F7F8);
  static const Color _textDark = Color(0xFF1E1E1E);
  static const Color _statusRed = Color(0xFFE53935);
  static const Color _statusGreen = Color(0xFF22C55E);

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

  bool get _isLiveApiSession => widget.orderSession != null;

  PaymentSimulationScenario get _activeScenario {
    return widget.scenario ??
        PaymentPage.globalScenario ??
        PaymentPage.defaultScenarioFromEnvironment;
  }

  @override
  void initState() {
    super.initState();
    final session = widget.orderSession;
    if (session != null) {
      _lockedNominal = session.totalAmount;
      _remainingSeconds =
          session.remainingSeconds > 0 ? session.remainingSeconds : 300;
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
      final cart = CartProvider.maybeOf(context, listen: false);
      final grandTotal =
          cart?.items.fold(0, (sum, item) => sum + item.totalPrice) ?? 0;
      _lockedNominal = grandTotal;
      _nominalInitialized = true;
    }

    if (!_isLiveApiSession) {
      _initiateSimulationIfNeeded();
    }
  }

  void _startLiveOrderMonitoring() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _paymentState != PaymentState.pending) return;
      if (_remainingSeconds > 0) {
        setState(() {
          _remainingSeconds--;
        });
      }
      if (_remainingSeconds <= 0) {
        _pollOrderStatus();
      }
    });

    _pollingTimer = Timer.periodic(widget.pollInterval, (_) {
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

      if (!mounted || _paymentState != PaymentState.pending) return;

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
    if (_paymentState != PaymentState.pending) return;
    if (_simulationTimer != null) return;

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
    if (!mounted || _paymentState != PaymentState.pending) return;
    _cancelAllTimers();

    setState(() {
      _paymentState = PaymentState.failed;
    });

    _autoNavigateTimer = Timer(widget.resultDisplayDuration, () {
      if (!mounted) return;
      final cart = CartProvider.maybeOf(context, listen: false);
      cart?.clear();
      _navigateToScreensaver();
    });
  }

  void _triggerSuccess() {
    if (!mounted || _paymentState != PaymentState.pending) return;
    _cancelAllTimers();

    setState(() {
      _paymentState = PaymentState.success;
    });

    _autoNavigateTimer = Timer(widget.resultDisplayDuration, () {
      if (!mounted) return;
      final cart = CartProvider.maybeOf(context, listen: false);
      cart?.clear();
      _navigateToScreensaver();
    });
  }

  void _handleQrTapped() {
    if (!mounted || _paymentState != PaymentState.pending) return;
    if (_isLiveApiSession) return;
    _triggerSuccess();
  }

  void _handleCancelOrder() {
    if (!mounted || _paymentState != PaymentState.pending) return;
    final session = widget.orderSession;
    if (session != null) {
      unawaited(KioskApiService.instance.cancelOrder(session.orderCode));
    }
    _triggerFailure();
  }

  Future<void> _copyQrisForSimulator() async {
    final session = widget.orderSession;
    if (session == null) return;
    final textToCopy = (session.qrUrl?.isNotEmpty == true)
        ? session.qrUrl!
        : (session.qrString ?? '');
    if (textToCopy.isEmpty) return;

    await Clipboard.setData(ClipboardData(text: textToCopy));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Data QRIS disalin untuk Midtrans Simulator.'),
        duration: Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _navigateToScreensaver() {
    if (_isNavigating) return;
    _isNavigating = true;
    _cancelAllTimers();

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const ScreensaverScreen()),
      (route) => false,
    );
  }

  String _formatCountdown(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    final mins = (safe ~/ 60).toString().padLeft(2, '0');
    final secs = (safe % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final isPending = _paymentState == PaymentState.pending;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: _scaffoldBg,
        body: SafeArea(
          child: Column(
            children: [
              if (isPending) _buildHeaderBar(),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 16,
                      ),
                      child: _buildMainPaymentCard(),
                    ),
                  ),
                ),
              ),
              if (isPending) _buildBottomPanel(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderBar() {
    return Container(
      key: const ValueKey('payment_header_bar'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            offset: const Offset(0, 2),
            blurRadius: 4,
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'SMART H-EAT',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: _brandPrimary,
                  letterSpacing: 0.5,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Pembayaran',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: _textDark,
                  letterSpacing: -0.3,
                ),
              ),
            ],
          ),
          if (_isLiveApiSession)
            Container(
              key: const ValueKey('payment_countdown_badge'),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFFECE5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.timer_outlined,
                    size: 16,
                    color: _brandPrimary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _formatCountdown(_remainingSeconds),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: _brandPrimary,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMainPaymentCard() {
    return Container(
      key: const ValueKey('main_payment_card'),
      constraints: const BoxConstraints(maxWidth: 480),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 20,
            spreadRadius: 0,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildNominalHeaderBanner(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: Center(child: _buildCardContent()),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNominalHeaderBanner() {
    final formatted = PaymentPage.formatNominal(_lockedNominal);

    return Container(
      key: const ValueKey('nominal_header_banner'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [_bannerGradientStart, _bannerGradientEnd],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            formatted,
            style: const TextStyle(
              fontSize: 42,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              letterSpacing: 0.5,
            ),
          ),
          if (_isLiveApiSession && widget.orderSession!.orderCode.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              widget.orderSession!.orderCode,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.white.withValues(alpha: 0.9),
                letterSpacing: 0.5,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCardContent() {
    switch (_paymentState) {
      case PaymentState.pending:
        return _buildQrCodeContainer();
      case PaymentState.failed:
        return _buildFailedStatusBox();
      case PaymentState.success:
        return _buildSuccessStatusBox();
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
          errorBuilder: (_, _, _) => const _QrCodeDisplay(),
        );
      }
    }
    return const _QrCodeDisplay();
  }

  Widget _buildQrCodeContainer() {
    final canTap = _paymentState == PaymentState.pending && !_isLiveApiSession;
    final session = widget.orderSession;
    final hasCopyableQris = session != null &&
        ((session.qrUrl?.isNotEmpty ?? false) ||
            (session.qrString?.isNotEmpty ?? false));

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            key: const ValueKey('qr_code_container'),
            onTap: canTap ? _handleQrTapped : null,
            borderRadius: BorderRadius.circular(16),
            splashColor: _brandPrimary.withValues(alpha: 0.12),
            highlightColor: _brandPrimary.withValues(alpha: 0.06),
            child: Ink(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.black, width: 3.5),
              ),
              padding: const EdgeInsets.all(14),
              child: _buildQrInnerContent(),
            ),
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Pindai kode QR untuk melakukan pembayaran',
          key: ValueKey('qr_scan_instruction'),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Color(0xFF666666),
          ),
        ),
        if (kDebugMode && hasCopyableQris) ...[
          const SizedBox(height: 12),
          TextButton.icon(
            key: const ValueKey('copy_qris_debug_button'),
            onPressed: _copyQrisForSimulator,
            icon: const Icon(Icons.copy_rounded, size: 16),
            label: const Text(
              'Salin QRIS (Midtrans Simulator)',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            style: TextButton.styleFrom(
              foregroundColor: _brandPrimary,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildFailedStatusBox() {
    return Container(
      key: const ValueKey('failed_status_box'),
      width: 260,
      height: 260,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _statusRed, width: 1.5),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Text(
            'Pembayaran Gagal',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: _textDark,
              letterSpacing: -0.2,
            ),
          ),
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              color: _statusRed,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Center(
              child: Icon(Icons.close_rounded, color: Colors.white, size: 42),
            ),
          ),
          const Text(
            'Pembayaran tidak berhasil dan sesi pesanan telah berakhir.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _textDark,
              letterSpacing: 0.2,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessStatusBox() {
    return Container(
      key: const ValueKey('success_status_box'),
      width: 260,
      height: 260,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _statusGreen, width: 1.5),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Text(
            'Pembayaran Berhasil',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: _textDark,
              letterSpacing: -0.2,
            ),
          ),
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              color: _statusGreen,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Center(
              child: Icon(Icons.check_rounded, color: Colors.white, size: 42),
            ),
          ),
          if (_queueNumber != null && _queueNumber!.isNotEmpty)
            Text(
              'Antrean: $_queueNumber',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: _statusGreen,
              ),
            ),
          const Text(
            'Pesanan Anda berhasil diproses dan akan segera disiapkan.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _textDark,
              letterSpacing: 0.2,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomPanel() {
    return Container(
      key: const ValueKey('payment_bottom_panel'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            offset: const Offset(0, -2),
            blurRadius: 4,
          ),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton(
          key: const ValueKey('cancel_order_button'),
          onPressed: _handleCancelOrder,
          style: ElevatedButton.styleFrom(
            backgroundColor: _brandPrimary,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text(
            'Batalkan Pesanan',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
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
      (_) => List.generate(_gridSize, (_) => false),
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

    final random = Random(42);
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
      ..color = Colors.black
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
