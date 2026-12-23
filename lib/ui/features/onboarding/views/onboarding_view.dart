import 'dart:math' as math;

import 'package:calorie_track/domain/models/user_profile.dart';
import 'package:calorie_track/ui/core/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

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

            // Animated brand hero (glides upward when sheet opens)
            AnimatedPositioned(
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              left: 0,
              right: 0,
              top: _showSheet ? 76 : size.height * 0.34,
              child: AnimatedBuilder(
                animation: _introController,
                builder: (context, _) {
                  final t = _introController.value;
                  final textOpacity = ((t - 0.62) / 0.25).clamp(0.0, 1.0);
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 92,
                        height: 92,
                        child: CustomPaint(
                          painter: _SparkIgnitionLogoPainter(progress: t),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Opacity(
                        opacity: textOpacity,
                        child: const Text(
                          'CalBurn',
                          style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1.0,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Opacity(
                        opacity: textOpacity,
                        child: const Text(
                          'OWN YOUR BURN.',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.1,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Opacity(
                        opacity: textOpacity * 0.72,
                        child: const Text(
                          'created by niko',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.4,
                            color: AppColors.textSecondary,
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
              duration: const Duration(milliseconds: 650),
              curve: Curves.easeOutCubic,
              left: 0,
              right: 0,
              bottom: _showSheet ? 0 : -420,
              child: Container(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 34),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Let's set you up",
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF111827),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Saved offline on your device. No account needed.',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Name',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF111827),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _nameController,
                        style: const TextStyle(
                          color: Color(0xFF111827),
                          fontWeight: FontWeight.w600,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Enter your name',
                          hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                          filled: true,
                          fillColor: const Color(0xFFF6F5F4),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: Color(0xFFE7E5E4),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: AppColors.primary,
                              width: 1.6,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          const Text(
                            'Age (DD/MM/YYYY)',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF111827),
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
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryDark,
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
                        style: const TextStyle(
                          color: Color(0xFF111827),
                          fontWeight: FontWeight.w600,
                        ),
                        decoration: InputDecoration(
                          hintText: 'DD/MM/YYYY',
                          hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                          filled: true,
                          fillColor: const Color(0xFFF6F5F4),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: Color(0xFFE7E5E4),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: AppColors.primary,
                              width: 1.6,
                            ),
                          ),
                        ),
                      ),
                      if (_errorText != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _errorText!,
                          style: const TextStyle(
                            color: AppColors.overLimit,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton(
                          onPressed: _isBurning ? null : _submit,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                          child: const Text(
                            'Get Started',
                            style: TextStyle(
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
    final radius = size.width * 0.40;

    // Track ring
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white.withAlpha(56)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.5,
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
          ..strokeWidth = 6.5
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
          4.5,
          Paint()..color = const Color(0xFFFDE047),
        );
      }
    }

    // Spark drop from top of ring into center
    final dropP = ((progress - 0.44) / 0.14).clamp(0.0, 1.0);
    if (dropP > 0 && dropP < 1.0) {
      final y = (center.dy - radius) + dropP * (radius + 10);
      canvas.drawCircle(
        Offset(center.dx, y),
        3.8,
        Paint()..color = Colors.white,
      );
    }

    // Ignition flame burst
    final flameP = ((progress - 0.54) / 0.24).clamp(0.0, 1.0);
    if (flameP > 0) {
      final scale = Curves.elasticOut.transform(flameP).clamp(0.1, 1.25);
      canvas.save();
      canvas.translate(center.dx, center.dy + 12);
      canvas.scale(scale);

      final path = Path()
        ..moveTo(0, -28)
        ..cubicTo(10, -14, 18, -4, 15, 7)
        ..cubicTo(12, 16, -12, 16, -15, 7)
        ..cubicTo(-18, -2, -10, -12, -5, -18)
        ..cubicTo(-4, -10, -1, -8, 0, -28)
        ..close();

      canvas.drawPath(
        path,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [AppColors.primary, Color(0xFFFDE047), Colors.white],
          ).createShader(const Rect.fromLTWH(-18, -28, 36, 44)),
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
  _FlameBurnTransitionPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width / 2, 122);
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
    return oldDelegate.progress != progress;
  }
}
