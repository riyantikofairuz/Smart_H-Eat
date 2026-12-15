import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../../shared/utils/app_responsive.dart';
import '../../shared/theme/app_theme.dart';
import 'menu_screen.dart';

class ScreensaverScreen extends StatefulWidget {
  const ScreensaverScreen({super.key});

  @override
  State<ScreensaverScreen> createState() => _ScreensaverScreenState();
}

class _ScreensaverScreenState extends State<ScreensaverScreen>
    with TickerProviderStateMixin {
  late VideoPlayerController _videoController;
  late AnimationController _entranceController;
  late Animation<double> _entranceFade;
  late Animation<Offset> _entranceSlide;
  late AnimationController _exitOverlayController;
  late Animation<double> _exitOverlayOpacity;

  bool _isVideoInitialized = false;
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();

    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    _videoController = VideoPlayerController.asset('assets/video_promotion.mp4')
      ..initialize()
          .then((_) {
            if (!mounted) return;
            setState(() {
              _isVideoInitialized = true;
            });
            _videoController.setLooping(true);
            _videoController.play();
          })
          .catchError((error) {
            debugPrint('Video initialization failed: $error');
          });

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    )..forward();

    final entranceCurve = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    );
    _entranceFade = Tween<double>(begin: 0.0, end: 1.0).animate(entranceCurve);
    _entranceSlide = Tween<Offset>(
      begin: const Offset(0, 0.03),
      end: Offset.zero,
    ).animate(entranceCurve);

    _exitOverlayController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );

    _exitOverlayOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _exitOverlayController,
        curve: Curves.easeOutCubic,
      ),
    );
  }

  @override
  void dispose() {
    _videoController.dispose();
    _entranceController.dispose();
    _exitOverlayController.dispose();
    super.dispose();
  }

  Future<void> _handleTap() async {
    if (_isNavigating) return;
    _isNavigating = true;

    await _exitOverlayController.forward();

    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 320),
        reverseTransitionDuration: const Duration(milliseconds: 240),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const MenuScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            ),
            child: child,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final responsive = AppResponsive.of(context);
    final headlineSize = responsive.isVeryNarrow
        ? 24.0
        : (responsive.isCompact ? 28.0 : (responsive.isExpanded ? 40.0 : 32.0));
    final ctaSize = responsive.isCompact
        ? 14.0
        : (responsive.isExpanded ? 16.0 : 15.0);
    final hPad = responsive.isCompact ? 20.0 : 32.0;
    final bottomPad = responsive.isShortHeight
        ? 32.0
        : (responsive.isExpanded ? 64.0 : 48.0);

    return Scaffold(
      backgroundColor: const Color(0xFF12110F),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _handleTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_isVideoInitialized && _videoController.value.isInitialized)
              SizedBox.expand(
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: _videoController.value.size.width > 0
                        ? _videoController.value.size.width
                        : 16,
                    height: _videoController.value.size.height > 0
                        ? _videoController.value.size.height
                        : 9,
                    child: VideoPlayer(_videoController),
                  ),
                ),
              ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.0, 0.45, 0.75, 1.0],
                    colors: [
                      Colors.black.withValues(alpha: 0.12),
                      Colors.black.withValues(alpha: 0.18),
                      Colors.black.withValues(alpha: 0.62),
                      Colors.black.withValues(alpha: 0.86),
                    ],
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(hPad, 24, hPad, bottomPad),
                    child: FadeTransition(
                      opacity: _entranceFade,
                      child: SlideTransition(
                        position: _entranceSlide,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 12),
                            Text(
                              'Hidangan hangat siap santap\ndalam hitungan menit',
                              style: CustomerTheme.display(
                                size: headlineSize,
                                weight: FontWeight.w600,
                                color: const Color(0xFFEFE9DE),
                                height: 1.15,
                                letterSpacing: -0.4,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    'Sentuh layar untuk mulai memesan',
                                    style: CustomerTheme.sans(
                                      size: ctaSize,
                                      weight: FontWeight.w500,
                                      color: const Color(0xFFD6CEC2),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 18,
                                  color: Color(0xFFD6CEC2),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            IgnorePointer(
              child: FadeTransition(
                opacity: _exitOverlayOpacity,
                child: const ColoredBox(color: Color(0xFF12110F)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
