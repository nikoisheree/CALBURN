import 'dart:math' as math;

import 'package:calorie_track/ui/core/app_theme.dart';
import 'package:flutter/material.dart';

class TourStep {
  const TourStep({
    required this.title,
    required this.description,
    this.targetKey,
    this.tabIndex,
    this.icon = Icons.auto_awesome_rounded,
  });

  final String title;
  final String description;
  final GlobalKey? targetKey;
  final int? tabIndex;
  final IconData icon;
}

class GuidedTourOverlay extends StatefulWidget {
  const GuidedTourOverlay({
    super.key,
    required this.steps,
    required this.onTabChanged,
    required this.onComplete,
  });

  final List<TourStep> steps;
  final ValueChanged<int> onTabChanged;
  final VoidCallback onComplete;

  @override
  State<GuidedTourOverlay> createState() => _GuidedTourOverlayState();
}

class _GuidedTourOverlayState extends State<GuidedTourOverlay>
    with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  Rect? _targetRect;
  Rect? _previousRect;
  int _measureGeneration = 0;
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _activateStep(0);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _activateStep(int index) {
    final generation = ++_measureGeneration;
    final step = widget.steps[index];
    setState(() {
      _previousRect = _targetRect;
      _currentIndex = index;
    });

    final tabIndex = step.tabIndex;
    if (tabIndex != null) {
      widget.onTabChanged(tabIndex);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollAndMeasure(step, generation);
    });
  }

  Future<void> _scrollAndMeasure(TourStep step, int generation) async {
    final ctx = step.targetKey?.currentContext;
    if (ctx == null) {
      // Allow a short frame delay if switching tabs
      await Future<void>.delayed(const Duration(milliseconds: 120));
      if (!mounted || generation != _measureGeneration) {
        return;
      }
    }

    final targetCtx = step.targetKey?.currentContext;
    if (targetCtx != null && targetCtx.mounted) {
      try {
        await Scrollable.ensureVisible(
          targetCtx,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          alignment: 0.25,
        );
      } catch (_) {
        // Non-scrollable target (e.g. AppBar icon or BottomNavigationBar item).
      }
    }

    if (!mounted || generation != _measureGeneration) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || generation != _measureGeneration) {
        return;
      }
      final measured = _measureKey(step.targetKey);
      setState(() {
        _previousRect = _targetRect;
        _targetRect = measured;
      });
    });
  }

  Rect? _measureKey(GlobalKey? key) {
    final ctx = key?.currentContext;
    if (ctx == null) {
      return null;
    }
    final renderObject = ctx.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) {
      return null;
    }
    final overlayBox = context.findRenderObject();
    if (overlayBox is! RenderBox || !overlayBox.hasSize) {
      return null;
    }
    final topLeft = overlayBox.globalToLocal(
      renderObject.localToGlobal(Offset.zero),
    );
    return topLeft & renderObject.size;
  }

  void _next() {
    if (_currentIndex >= widget.steps.length - 1) {
      widget.onComplete();
    } else {
      _activateStep(_currentIndex + 1);
    }
  }

  void _back() {
    if (_currentIndex > 0) {
      _activateStep(_currentIndex - 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.steps[_currentIndex];
    final size = MediaQuery.of(context).size;
    final padding = MediaQuery.of(context).padding;
    final isLast = _currentIndex == widget.steps.length - 1;

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Dimmed spotlight backdrop
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _next,
            child: TweenAnimationBuilder<double>(
              key: ValueKey<int>(_currentIndex),
              tween: Tween<double>(begin: 0, end: 1),
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutCubic,
              builder: (context, morph, _) {
                final animatedRect = _lerpRect(
                  _previousRect,
                  _targetRect,
                  morph,
                );
                return AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, _) {
                    return CustomPaint(
                      painter: _SpotlightPainter(
                        targetRect: animatedRect,
                        pulse: _pulseController.value,
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // Safely positioned tooltip card
          _buildTooltipCard(
            step: step,
            screenSize: size,
            safePadding: padding,
            isLast: isLast,
          ),
        ],
      ),
    );
  }

  Rect? _lerpRect(Rect? a, Rect? b, double t) {
    if (a == null && b == null) {
      return null;
    }
    if (a == null) {
      return b;
    }
    if (b == null) {
      return a;
    }
    return Rect.lerp(a, b, t);
  }

  Widget _buildTooltipCard({
    required TourStep step,
    required Size screenSize,
    required EdgeInsets safePadding,
    required bool isLast,
  }) {
    const horizontalMargin = 16.0;
    const estimatedCardHeight = 228.0;
    const gap = 14.0;

    final minTop = safePadding.top + 14.0;
    final maxTop = math.max(
      minTop,
      screenSize.height - safePadding.bottom - estimatedCardHeight - 14.0,
    );

    final double top;
    final rect = _targetRect;
    if (rect == null) {
      top = ((screenSize.height - estimatedCardHeight) / 2)
          .clamp(minTop, maxTop)
          .toDouble();
    } else {
      final spaceBelow = screenSize.height - safePadding.bottom - rect.bottom;
      if (spaceBelow >= estimatedCardHeight + gap) {
        top = (rect.bottom + gap).clamp(minTop, maxTop).toDouble();
      } else {
        top = (rect.top - estimatedCardHeight - gap)
            .clamp(minTop, maxTop)
            .toDouble();
      }
    }

    return AnimatedPositioned(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      left: horizontalMargin,
      right: horizontalMargin,
      top: top,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: Container(
          key: ValueKey<int>(_currentIndex),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surfaceDark.withAlpha(248),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.primary.withAlpha(140)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(150),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
              BoxShadow(
                color: AppColors.primary.withAlpha(55),
                blurRadius: 18,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withAlpha(38),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      step.icon,
                      size: 18,
                      color: AppColors.primaryLight,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      step.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.backgroundMid,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.borderDark),
                    ),
                    child: Text(
                      '${_currentIndex + 1} / ${widget.steps.length}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryLight,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                step.description,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: List.generate(widget.steps.length, (i) {
                  final active = i == _currentIndex;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.only(right: 5),
                    width: active ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: active
                          ? AppColors.primary
                          : (i < _currentIndex
                              ? AppColors.primary.withAlpha(110)
                              : AppColors.borderDark),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  TextButton(
                    onPressed: widget.onComplete,
                    child: const Text(
                      'Skip',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                  const Spacer(),
                  if (_currentIndex > 0) ...[
                    OutlinedButton(
                      onPressed: _back,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: AppColors.borderDark),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                      ),
                      child: const Text('Back'),
                    ),
                    const SizedBox(width: 8),
                  ],
                  FilledButton(
                    onPressed: _next,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 9,
                      ),
                    ),
                    child: Text(isLast ? 'Done' : 'Next'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpotlightPainter extends CustomPainter {
  _SpotlightPainter({
    required this.targetRect,
    required this.pulse,
  });

  final Rect? targetRect;
  final double pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final fullPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    final rect = targetRect;

    if (rect == null) {
      canvas.drawPath(
        fullPath,
        Paint()..color = Colors.black.withAlpha(185),
      );
      return;
    }

    final rawPadded = rect.inflate(6);
    final maxRight = math.max(4.0, size.width - 4.0);
    final maxBottom = math.max(4.0, size.height - 4.0);
    final clampedLeft = rawPadded.left.clamp(4.0, maxRight).toDouble();
    final clampedTop = rawPadded.top.clamp(4.0, maxBottom).toDouble();
    final clampedRight = rawPadded.right.clamp(clampedLeft, maxRight).toDouble();
    final clampedBottom = rawPadded.bottom.clamp(clampedTop, maxBottom).toDouble();
    final padded = Rect.fromLTRB(
      clampedLeft,
      clampedTop,
      clampedRight,
      clampedBottom,
    );
    final holeRRect = RRect.fromRectAndRadius(
      padded,
      const Radius.circular(16),
    );
    final holePath = Path()..addRRect(holeRRect);
    final backdrop = Path.combine(
      PathOperation.difference,
      fullPath,
      holePath,
    );

    canvas.drawPath(
      backdrop,
      Paint()..color = Colors.black.withAlpha(185),
    );

    final glowPaint = Paint()
      ..color = AppColors.primary.withAlpha((90 + (70 * pulse)).round())
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawRRect(holeRRect, glowPaint);

    final borderPaint = Paint()
      ..color = AppColors.emberGold.withAlpha((155 + (80 * pulse)).round())
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRRect(holeRRect, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter oldDelegate) {
    return oldDelegate.targetRect != targetRect || oldDelegate.pulse != pulse;
  }
}
