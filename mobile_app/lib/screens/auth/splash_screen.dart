import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../main_navigation_screen.dart';
import 'login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  static const String _brandTitle = 'MEKONG FOOD AI';

  late final AnimationController _controller;
  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;
  late final Animation<double> _subtitleFade;
  late final Animation<Offset> _subtitleSlide;
  late final List<Animation<double>> _letterAnimations;

  bool _started = false;
  Timer? _navTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1550),
    );

    _logoFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.38, curve: Curves.easeOut),
    );
    _logoScale = Tween<double>(begin: 0.78, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.42, curve: Curves.easeOutBack),
      ),
    );

    _letterAnimations = List<Animation<double>>.generate(_brandTitle.length, (index) {
      final start = 0.16 + (index * 0.032);
      final end = (start + 0.24).clamp(0.0, 0.86);
      return CurvedAnimation(
        parent: _controller,
        curve: Interval(start, end, curve: Curves.easeOutCubic),
      );
    });

    _subtitleFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.68, 0.96, curve: Curves.easeIn),
    );
    _subtitleSlide = Tween<Offset>(
      begin: const Offset(0, 0.22),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.68, 0.96, curve: Curves.easeOutCubic),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (reduceMotion) {
      _controller.value = 1.0;
      _navTimer = Timer(const Duration(milliseconds: 350), _navigateNext);
    } else {
      _controller.forward();
      _navTimer = Timer(const Duration(milliseconds: 1950), _navigateNext);
    }
  }

  void _navigateNext() {
    if (!mounted) return;
    final authProvider = context.read<AuthProvider>();
    final Widget targetScreen = authProvider.isAuthenticated
        ? const MainNavigationScreen()
        : const LoginScreen();

    final reduceMotion = MediaQuery.of(context).disableAnimations;
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => targetScreen,
        transitionDuration: Duration(milliseconds: reduceMotion ? 150 : 450),
        transitionsBuilder: (_, animation, __, child) {
          if (reduceMotion) {
            return FadeTransition(opacity: animation, child: child);
          }
          final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? const [Color(0xFF101D15), Color(0xFF193022), Color(0xFF1F3B2B)]
          : const [AppTheme.creamWhite, Color(0xFFF3F8EE), AppTheme.primaryLight],
    );
    final primaryTextColor = isDark ? Colors.white : AppTheme.primaryDark;
    final subtitleColor = isDark ? const Color(0xFFB4C4B8) : AppTheme.textMuted;
    final loaderColor = isDark ? const Color(0xFF6EE7A0) : AppTheme.primaryGreen;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: bgGradient),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _MekongBackdropPainter(isDark: isDark),
              ),
            ),
            SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Logo: Fade In + Scale
                      FadeTransition(
                        opacity: _logoFade,
                        child: ScaleTransition(
                          scale: _logoScale,
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.06)
                                  : Colors.white.withValues(alpha: 0.72),
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.primaryGreen.withValues(alpha: isDark ? 0.25 : 0.14),
                                  blurRadius: 28,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: Image.asset(
                              'assets/images/Logo.png',
                              width: 108,
                              height: 108,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 26),

                      // "MEKONG FOOD AI" with Letter Stagger (Opacity + Slide-Up + Blur)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: AnimatedBuilder(
                          animation: _controller,
                          builder: (context, _) {
                            return Row(
                              mainAxisSize: MainAxisSize.min,
                              children: List.generate(_brandTitle.length, (index) {
                                final char = _brandTitle[index];
                                if (char == ' ') {
                                  return const SizedBox(width: 8);
                                }
                                final t = _letterAnimations[index].value;
                                final blurSigma = (6.0 * (1.0 - t)).clamp(0.0, 6.0);
                                final isAiSuffix = index >= 12;
                                return Opacity(
                                  opacity: t.clamp(0.0, 1.0),
                                  child: Transform.translate(
                                    offset: Offset(0, 14.0 * (1.0 - t)),
                                    child: ImageFiltered(
                                      imageFilter: ImageFilter.blur(
                                        sigmaX: blurSigma,
                                        sigmaY: blurSigma,
                                      ),
                                      child: Text(
                                        char,
                                        style: TextStyle(
                                          fontSize: 27,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 1.4,
                                          color: isAiSuffix
                                              ? AppTheme.accentOrange
                                              : primaryTextColor,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Subtitle fades in after brand title
                      FadeTransition(
                        opacity: _subtitleFade,
                        child: SlideTransition(
                          position: _subtitleSlide,
                          child: Text(
                            'Nhận Dạng & Khám Phá Ẩm Thực\nĐồng Bằng Sông Cửu Long',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.5,
                              color: subtitleColor,
                              fontWeight: FontWeight.w500,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 44),

                      FadeTransition(
                        opacity: _subtitleFade,
                        child: SizedBox(
                          width: 26,
                          height: 26,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: loaderColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MekongBackdropPainter extends CustomPainter {
  final bool isDark;

  _MekongBackdropPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final circlePaint = Paint()
      ..color = (isDark ? const Color(0xFF5DB07E) : AppTheme.primaryGreen)
          .withValues(alpha: isDark ? 0.08 : 0.06)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(size.width * 0.88, size.height * 0.14),
      size.width * 0.34,
      circlePaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.12, size.height * 0.28),
      size.width * 0.2,
      Paint()
        ..color = AppTheme.accentOrange.withValues(alpha: isDark ? 0.07 : 0.08)
        ..style = PaintingStyle.fill,
    );

    // Subtle Mekong river waves at bottom
    final wavePaint1 = Paint()
      ..color = (isDark ? const Color(0xFF5DB07E) : AppTheme.primaryGreen)
          .withValues(alpha: isDark ? 0.12 : 0.09)
      ..style = PaintingStyle.fill;

    final path1 = Path()..moveTo(0, size.height * 0.84);
    for (double x = 0; x <= size.width; x += 8) {
      final y = size.height * 0.84 +
          math.sin((x / size.width) * math.pi * 2.2) * 16;
      path1.lineTo(x, y);
    }
    path1
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path1, wavePaint1);

    final wavePaint2 = Paint()
      ..color = (isDark ? const Color(0xFF3E8C60) : AppTheme.primaryGreen)
          .withValues(alpha: isDark ? 0.09 : 0.06)
      ..style = PaintingStyle.fill;

    final path2 = Path()..moveTo(0, size.height * 0.90);
    for (double x = 0; x <= size.width; x += 8) {
      final y = size.height * 0.90 +
          math.cos((x / size.width) * math.pi * 2.0 + 0.8) * 14;
      path2.lineTo(x, y);
    }
    path2
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path2, wavePaint2);
  }

  @override
  bool shouldRepaint(covariant _MekongBackdropPainter oldDelegate) {
    return oldDelegate.isDark != isDark;
  }
}
