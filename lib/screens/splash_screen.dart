import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants/fonts.dart';
import '../constants/palette.dart';
import 'home_screen.dart';

class BrandSplashScreen extends StatefulWidget {
  const BrandSplashScreen({super.key});

  @override
  State<BrandSplashScreen> createState() => _BrandSplashScreenState();
}

class _BrandSplashScreenState extends State<BrandSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnim;
  late final Animation<double> _fadeAnim;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _scaleAnim = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
    );
    _fadeAnim = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeIn,
    );
    _controller.forward();

    _timer = Timer(const Duration(milliseconds: 2800), _navigateToHome);
  }

  void _navigateToHome() {
    if (mounted) {
      _timer?.cancel();
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 500),
          pageBuilder: (_, _, _) => const CleanHomeScreen(),
          transitionsBuilder: (_, anim, _, child) =>
              FadeTransition(opacity: anim, child: child),
        ),
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppPalette.surfaceWhite,
      body: InkWell(
        onTap: _navigateToHome,
        child: SafeArea(
          child: Center(
            child: Column(
              children: [
                const Spacer(flex: 3),
                // Custom Interlocking Infinity + Trust Spark + Hand Logo
                ScaleTransition(
                  scale: _scaleAnim,
                  child: SizedBox(
                    width: 170,
                    height: 165,
                    child: CustomPaint(
                      painter: DaylightInfinityHandLogoPainter(),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Brand Title Stack: "campus" + "COLEND" + "MICRO-TRUST P2P NETWORK"
                FadeTransition(
                  opacity: _fadeAnim,
                  child: Column(
                    children: [
                      Text(
                        'campus',
                        style: GoogleFonts.bricolageGrotesque(
                          fontSize: 34,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF5B67CA),
                          letterSpacing: -0.5,
                          height: 1.0,
                        ),
                      ),
                      Text(
                        'COLEND',
                        style: GoogleFonts.bricolageGrotesque(
                          fontSize: 38,
                          fontWeight: FontWeight.w800,
                          color: AppPalette.trustEmerald,
                          letterSpacing: 1.2,
                          height: 1.05,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'MICRO-TRUST P2P NETWORK',
                        style: GoogleFonts.dmSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.8,
                          color: AppPalette.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(flex: 3),
                // Developer Identity Block (M. Anishka & Roll No)
                FadeTransition(
                  opacity: _fadeAnim,
                  child: Column(
                    children: [
                      Text(
                        'DEVELOPED BY: M. Anishka',
                        style: GoogleFonts.dmSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: AppPalette.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'ROLL NO: 2451-24-737-110',
                        style: GoogleFonts.spaceMono(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppPalette.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Verified Campus Badge Pill
                      Container(
                        margin: const EdgeInsets.only(bottom: 24),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppPalette.background,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppPalette.borderLight),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'MVSR Campus Network Verified',
                              style: AppFonts.body(
                                size: 11.5,
                                weight: FontWeight.w600,
                                color: AppPalette.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.verified_rounded,
                              size: 15,
                              color: AppPalette.primaryIndigo,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Custom Painter rendering the glowing Emerald-Indigo Infinity Loop, Spark & Hand
class DaylightInfinityHandLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.36);
    const radius = 28.0;

    // Soft ambient emerald-indigo glow behind the infinity loops
    final glowPaint = Paint()
      ..color = AppPalette.trustEmerald.withValues(alpha: 0.18)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
    canvas.drawCircle(center, radius * 1.6, glowPaint);

    // Left Loop (Mint Emerald)
    final leftPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round
      ..shader = const LinearGradient(
        colors: [Color(0xFF10B981), Color(0xFF059669)],
      ).createShader(Rect.fromCircle(center: center, radius: 60));

    // Right Loop (Royal Indigo)
    final rightPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round
      ..shader = const LinearGradient(
        colors: [Color(0xFF4F46E5), Color(0xFF312E81)],
      ).createShader(Rect.fromCircle(center: center, radius: 60));

    canvas.drawCircle(Offset(center.dx - 20, center.dy), radius, leftPaint);
    canvas.drawCircle(Offset(center.dx + 20, center.dy), radius, rightPaint);

    // Center Trust Spark Star below the infinity intersection
    final sparkCenter = Offset(center.dx, center.dy + 38);
    final sparkPaint = Paint()
      ..color = AppPalette.emeraldDark
      ..style = PaintingStyle.fill;

    final starPath = Path()
      ..moveTo(sparkCenter.dx, sparkCenter.dy - 9)
      ..quadraticBezierTo(
        sparkCenter.dx,
        sparkCenter.dy,
        sparkCenter.dx + 9,
        sparkCenter.dy,
      )
      ..quadraticBezierTo(
        sparkCenter.dx,
        sparkCenter.dy,
        sparkCenter.dx,
        sparkCenter.dy + 9,
      )
      ..quadraticBezierTo(
        sparkCenter.dx,
        sparkCenter.dy,
        sparkCenter.dx - 9,
        sparkCenter.dy,
      )
      ..quadraticBezierTo(
        sparkCenter.dx,
        sparkCenter.dy,
        sparkCenter.dx,
        sparkCenter.dy - 9,
      );
    canvas.drawPath(starPath, sparkPaint);

    // Clean Stylized Supporting Hand Contour underneath the spark
    final handPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..color = AppPalette.textPrimary;

    final palmPath = Path()
      ..moveTo(center.dx - 44, sparkCenter.dy + 22)
      ..quadraticBezierTo(
        center.dx - 18,
        sparkCenter.dy + 12,
        center.dx + 6,
        sparkCenter.dy + 18,
      )
      ..quadraticBezierTo(
        center.dx + 28,
        sparkCenter.dy + 16,
        center.dx + 42,
        sparkCenter.dy + 4,
      )
      ..quadraticBezierTo(
        center.dx + 26,
        sparkCenter.dy + 30,
        center.dx - 8,
        sparkCenter.dy + 28,
      )
      ..quadraticBezierTo(
        center.dx - 28,
        sparkCenter.dy + 26,
        center.dx - 40,
        sparkCenter.dy + 32,
      );

    canvas.drawPath(palmPath, handPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
