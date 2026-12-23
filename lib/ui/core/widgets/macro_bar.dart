import 'package:calorie_track/ui/core/app_theme.dart';
import 'package:flutter/material.dart';

class MacroBar extends StatefulWidget {
  const MacroBar({
    super.key,
    required this.label,
    required this.grams,
    required this.goalGrams,
    required this.color,
  });

  final String label;
  final double grams;
  final int goalGrams;
  final Color color;

  @override
  State<MacroBar> createState() => _MacroBarState();
}

class _MacroBarState extends State<MacroBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmerController;

  bool get _goalHit => widget.goalGrams > 0 && widget.grams >= widget.goalGrams;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    if (_goalHit) {
      _shimmerController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant MacroBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final wasHit =
        oldWidget.goalGrams > 0 && oldWidget.grams >= oldWidget.goalGrams;
    if (_goalHit && !wasHit) {
      _shimmerController.repeat();
    } else if (!_goalHit && wasHit) {
      _shimmerController.stop();
      _shimmerController.value = 0;
    }
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final safeGoal = widget.goalGrams <= 0 ? 1 : widget.goalGrams;
    final progress = (widget.grams / safeGoal).clamp(0.0, 1.0).toDouble();
    final goalHit = _goalHit;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              widget.label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            if (goalHit)
              Icon(
                Icons.auto_awesome_rounded,
                size: 12,
                color: widget.color,
              ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            height: 8,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Container(color: widget.color.withAlpha(38)),
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: progress),
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) {
                    return FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: value,
                      child: Container(
                        decoration: BoxDecoration(
                          color: widget.color,
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: goalHit
                              ? [
                                  BoxShadow(
                                    color: widget.color.withAlpha(110),
                                    blurRadius: 8,
                                  ),
                                ]
                              : null,
                        ),
                        child: goalHit
                            ? AnimatedBuilder(
                                animation: _shimmerController,
                                builder: (context, _) {
                                  final t = _shimmerController.value;
                                  return DecoratedBox(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(999),
                                      gradient: LinearGradient(
                                        begin: Alignment(-1.8 + (3.6 * t), 0),
                                        end: Alignment(-0.8 + (3.6 * t), 0),
                                        colors: [
                                          Colors.white.withAlpha(0),
                                          Colors.white.withAlpha(125),
                                          Colors.white.withAlpha(0),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              )
                            : null,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${widget.grams.round()} / ${widget.goalGrams}g',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: goalHit ? widget.color : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
