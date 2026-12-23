import 'dart:math' as math;

import 'package:calorie_track/domain/models/user_profile.dart';
import 'package:calorie_track/ui/core/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class OnboardingView extends StatefulWidget {
  const OnboardingView({super.key, required this.onComplete});

  final Future<void> Function(UserProfile profile) onComplete;

  @override
  State<OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends State<OnboardingView>
    with TickerProviderStateMixin {
  late final AnimationController _introController;
  late final AnimationController _burnController;

  final _nameController = TextEditingController();
  final _dobController = TextEditingController();
  bool _showSheet = false;
  bool _isBurning = false;
  String? _errorText;
  int? _computedAge;

  @override
  void initState() {
    super.initState();
    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..forward();

    _burnController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _introController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted && !_showSheet) {
        setState(() => _showSheet = true);
      }
    });
  }

  @override
  void dispose() {
    _introController.dispose();
    _burnController.dispose();
    _nameController.dispose();
    _dobController.dispose();
    super.dispose();
  }

  void _skipIntro() {
    if (!_showSheet) {
      _introController.value = 1.0;
      setState(() => _showSheet = true);
    }
  }

  DateTime? _parseDob(String value) {
    final match = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$').firstMatch(value.trim());
    if (match == null) {
      return null;
    }
    final day = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final year = int.parse(match.group(3)!);
    final now = DateTime.now();
    if (month < 1 ||
        month > 12 ||
        day < 1 ||
        day > 31 ||
        year < 1900 ||
        year > now.year) {
      return null;
    }
    final dob = DateTime(year, month, day);
    if (dob.year != year || dob.month != month || dob.day != day) {
      return null;
    }
    final profile = UserProfile(name: 'check', birthDate: dob);
    final age = profile.age;
    if (age < 5 || age > 120) {
      return null;
    }
    return dob;
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    final dob = _parseDob(_dobController.text);

    if (name.isEmpty) {
      setState(() => _errorText = 'Please enter your name');
      return;
    }
    if (dob == null) {
      setState(() => _errorText = 'Enter a valid date (DD/MM/YYYY)');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _errorText = null;
      _isBurning = true;
    });

    await _burnController.forward();
    await widget.onComplete(UserProfile(name: name, birthDate: dob));
  }

  InputDecoration _lightFieldDecoration(String hint) {
    const borderColor = Color(0xFFE7E5E4);
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.plusJakartaSans(
        color: const Color(0xFF9CA3AF),
        fontWeight: FontWeight.w500,
        fontSize: 15,
      ),
      filled: true,
      fillColor: const Color(0xFFF6F5F4),
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: borderColor, width: 1.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: borderColor, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final brandCenterTop = _showSheet
        ? (size.height * 0.22).clamp(115.0, 220.0).toDouble()
        : size.height * 0.36;

    return Scaffold(
      body: GestureDetector(
        onTap: _skipIntro,
        child: Stack(
          children: [
            // Dark Flame background
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.backgroundDark,
                    AppColors.backgroundMid,
                    Color(0xFF1E293B),
                  ],
                ),
              ),
            ),

            // Warm radial ember glow behind logo (matches preview.html)
            AnimatedPositioned(
              duration: const Duration(milliseconds: 750),
              curve: Curves.easeOutCubic,
              left: size.width / 2 - 140,
              top: brandCenterTop - 68,
              child: IgnorePointer(
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 550),
                  opacity: _showSheet ? 0.52 : 0.78,
                  child: Container(
                    width: 280,
                    height: 280,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.primary.withAlpha(96),
                          AppColors.primary.withAlpha(24),
                          AppColors.primary.withAlpha(0),
                        ],
                        stops: const [0.0, 0.45, 1.0],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Animated brand hero (centered cleanly in upper dark area)
            AnimatedPositioned(
              duration: const Duration(milliseconds: 720),
              curve: Curves.easeOutCubic,
              left: 0,
              right: 0,
              top: brandCenterTop,
              child: AnimatedBuilder(
                animation: _introController,
                builder: (context, _) {
                  final t = _introController.value;
                  final textOpacity = ((t - 0.62) / 0.25).clamp(0.0, 1.0);
                  final creditOpacity = ((t - 0.74) / 0.22).clamp(0.0, 1.0);
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 88,
                        height: 88,
                        child: CustomPaint(
                          painter: _SparkIgnitionLogoPainter(progress: t),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Opacity(
                        opacity: textOpacity,
                        child: Text(
                          'CalBurn',
                          style: GoogleFonts.sora(
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1.1,
                            height: 1.05,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Opacity(
                        opacity: textOpacity,
                        child: Text(
                          'OWN YOUR BURN.',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.9,
                            color: Colors.white.withAlpha(235),
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Opacity(
                        opacity: creditOpacity * 0.62,
                        child: Text(
                          'created by niko',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.4,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),

            // Minimal Offline Setup Sheet: Name + Age (DD/MM/YYYY)
            AnimatedPositioned(
              duration: const Duration(milliseconds: 680),
              curve: Curves.easeOutCubic,
              left: 0,
              right: 0,
              bottom: _showSheet ? 0 : -460,
              child: Container(
                padding: const EdgeInsets.fromLTRB(22, 28, 22, 32),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(32),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(95),
                      blurRadius: 44,
                      offset: const Offset(0, -14),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Let's set you up",
                        style: GoogleFonts.sora(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                          color: const Color(0xFF111827),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Saved offline on your device. No account needed.',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13.5,
                          color: const Color(0xFF6B7280),
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text(
                        'Name',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF111827),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _nameController,
                        style: GoogleFonts.plusJakartaSans(
                          color: const Color(0xFF111827),
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                        decoration: _lightFieldDecoration('Enter your name'),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Text(
                            'Age (DD/MM/YYYY)',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF111827),
                            ),
                          ),
                          const Spacer(),
                          if (_computedAge != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withAlpha(36),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '$_computedAge yrs old',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFFC2410C),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _dobController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          _DobSlashFormatter(),
                        ],
                        onChanged: (value) {
                          final parsed = _parseDob(value);
                          setState(() {
                            _computedAge = parsed == null
                                ? null
                                : UserProfile(name: '', birthDate: parsed).age;
                          });
                        },
                        style: GoogleFonts.plusJakartaSans(
                          color: const Color(0xFF111827),
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                        decoration: _lightFieldDecoration('DD/MM/YYYY'),
                      ),
                      if (_errorText != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _errorText!,
                          style: GoogleFonts.plusJakartaSans(
                            color: AppColors.overLimit,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 22),
                      Container(
                        width: double.infinity,
                        height: 52,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(15),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withAlpha(88),
                              blurRadius: 22,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: FilledButton(
                          onPressed: _isBurning ? null : _submit,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                          child: Text(
                            'Get Started',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Fire & sparks burn transition overlay
            if (_isBurning)
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _burnController,
                    builder: (context, _) {
                      return CustomPaint(
                        painter: _FlameBurnTransitionPainter(
                          progress: _burnController.value,
                          originY: brandCenterTop + 44,
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DobSlashFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final clamped = digits.length > 8 ? digits.substring(0, 8) : digits;
    final buffer = StringBuffer();
    for (var i = 0; i < clamped.length; i++) {
      buffer.write(clamped[i]);
      if ((i == 1 || i == 3) && i != clamped.length - 1) {
        buffer.write('/');
      }
    }
    final text = buffer.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

class _SparkIgnitionLogoPainter extends CustomPainter {
  _SparkIgnitionLogoPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.41;

    // Soft outer glow around the ring
    if (progress > 0.2) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = AppColors.primary.withAlpha(
            (46 * progress.clamp(0.0, 1.0)).round(),
          )
          ..style = PaintingStyle.stroke
          ..strokeWidth = 14
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
    }

    // Track ring
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white.withAlpha(54)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7.0,
    );

    // 0 -> 100% progress ring
    final ringP = (progress / 0.44).clamp(0.0, 1.0);
    if (ringP > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * ringP,
        false,
        Paint()
          ..color = AppColors.primaryLight
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7.0
          ..strokeCap = StrokeCap.round,
      );

      if (ringP < 1.0) {
        final angle = -math.pi / 2 + 2 * math.pi * ringP;
        final sparkPos = Offset(
          center.dx + math.cos(angle) * radius,
          center.dy + math.sin(angle) * radius,
        );
        canvas.drawCircle(
          sparkPos,
          4.8,
          Paint()..color = const Color(0xFFFDE047),
        );
      }
    }

    // Spark drop from top of ring into center
    final dropP = ((progress - 0.44) / 0.14).clamp(0.0, 1.0);
    if (dropP > 0 && dropP < 1.0) {
      final y = (center.dy - radius) + dropP * (radius + 6);
      canvas.drawCircle(
        Offset(center.dx, y),
        3.8,
        Paint()..color = Colors.white,
      );
    }

    // Sleek centered teardrop flame with white inner core (matches preview.html)
    final flameP = ((progress - 0.54) / 0.24).clamp(0.0, 1.0);
    if (flameP > 0) {
      final scale = Curves.elasticOut.transform(flameP).clamp(0.1, 1.22);
      canvas.save();
      canvas.translate(center.dx, center.dy + 2);
      canvas.scale(scale);

      // Soft warm glow behind flame
      canvas.drawCircle(
        const Offset(0, 2),
        16,
        Paint()
          ..color = AppColors.emberGold.withAlpha(70)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
      );

      // Outer teardrop flame (symmetric around x=0, centered vertically)
      final outerPath = Path()
        ..moveTo(0, -21)
        ..cubicTo(11, -7, 15, 2, 13, 10)
        ..cubicTo(11, 17, 5.5, 20, 0, 20)
        ..cubicTo(-5.5, 20, -11, 17, -13, 10)
        ..cubicTo(-15, 2, -11, -7, 0, -21)
        ..close();

      canvas.drawPath(
        outerPath,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [AppColors.primary, Color(0xFFFDE047), Colors.white],
            stops: [0.0, 0.55, 1.0],
          ).createShader(const Rect.fromLTWH(-15, -21, 30, 41)),
      );

      // Crisp white inner flame core
      final innerPath = Path()
        ..moveTo(0, -6)
        ..cubicTo(5.5, 2, 7.5, 6.5, 6.5, 11.5)
        ..cubicTo(5.5, 15.5, 3, 17.5, 0, 17.5)
        ..cubicTo(-3, 17.5, -5.5, 15.5, -6.5, 11.5)
        ..cubicTo(-7.5, 6.5, -5.5, 2, 0, -6)
        ..close();

      canvas.drawPath(
        innerPath,
        Paint()..color = Colors.white.withAlpha(240),
      );

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _SparkIgnitionLogoPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _FlameBurnTransitionPainter extends CustomPainter {
  _FlameBurnTransitionPainter({
    required this.progress,
    required this.originY,
  });

  final double progress;
  final double originY;

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width / 2, originY);
    final maxR = math.sqrt(
      size.width * size.width + size.height * size.height,
    );

    if (progress < 0.55) {
      final p = progress / 0.55;
      final r = maxR * Curves.easeOutCubic.transform(p);
      canvas.drawCircle(origin, r + 28, Paint()..color = const Color(0xFF7C2D12));
      canvas.drawCircle(origin, r + 8, Paint()..color = const Color(0xFFEA580C));
      canvas.drawCircle(
        origin,
        math.max(0, r - 24),
        Paint()..color = AppColors.primary,
      );
      canvas.drawCircle(
        origin,
        math.max(0, r - 64),
        Paint()..color = AppColors.emberGold,
      );
    } else {
      final p = (progress - 0.55) / 0.45;
      final yBottom = size.height * (1.1 - Curves.easeIn.transform(p) * 1.3);
      canvas.drawRect(
        Rect.fromLTRB(0, 0, size.width, yBottom + 36),
        Paint()..color = const Color(0xFF7C2D12),
      );
      canvas.drawRect(
        Rect.fromLTRB(0, 0, size.width, yBottom + 16),
        Paint()..color = const Color(0xFFEA580C),
      );
      canvas.drawRect(
        Rect.fromLTRB(0, 0, size.width, yBottom),
        Paint()..color = AppColors.primary,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _FlameBurnTransitionPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.originY != originY;
  }
}
