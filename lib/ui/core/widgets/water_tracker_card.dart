import 'package:calorie_track/ui/core/app_theme.dart';
import 'package:flutter/material.dart';

class WaterTrackerCard extends StatelessWidget {
  const WaterTrackerCard({
    super.key,
    required this.currentMl,
    required this.goalMl,
    required this.onAdd,
    required this.onRemove,
  });

  final int currentMl;
  final int goalMl;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  static const int _dropletCount = 8;
  static const Color _waterBlue = AppColors.fat;
  static const Color _waterLight = Color(0xFF38BDF8);
  static const Color _waterGlow = Color(0xFF22D3EE);

  @override
  Widget build(BuildContext context) {
    final safeGoal = goalMl <= 0 ? 2500 : goalMl;
    final currentLiters = (currentMl / 1000).toStringAsFixed(1);
    final goalLiters = (safeGoal / 1000).toStringAsFixed(1);
    final isGoalHit = currentMl >= safeGoal;
    final stepMl = safeGoal / _dropletCount;

    return Card(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: isGoalHit
              ? Border.all(color: _waterGlow.withAlpha(110))
              : null,
          boxShadow: isGoalHit
              ? [
                  BoxShadow(
                    color: _waterGlow.withAlpha(32),
                    blurRadius: 16,
                  ),
                ]
              : null,
        ),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: _waterBlue.withAlpha(36),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    isGoalHit
                        ? Icons.water_drop_rounded
                        : Icons.water_drop_outlined,
                    size: 18,
                    color: isGoalHit ? _waterGlow : _waterLight,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Hydration',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        '$currentLiters / $goalLiters L',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isGoalHit
                              ? _waterGlow
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                _WaterStepButton(
                  label: '-250',
                  onPressed: currentMl > 0 ? onRemove : null,
                  isPrimary: false,
                ),
                const SizedBox(width: 6),
                _WaterStepButton(
                  label: '+250',
                  onPressed: onAdd,
                  isPrimary: true,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: List.generate(_dropletCount, (index) {
                final fill = ((currentMl - (index * stepMl)) / stepMl)
                    .clamp(0.0, 1.0)
                    .toDouble();
                final isFull = fill >= 1.0;

                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: index == _dropletCount - 1 ? 0 : 6,
                    ),
                    child: _DropletPill(
                      fill: fill,
                      isFull: isFull,
                      isGoalHit: isGoalHit,
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class _DropletPill extends StatelessWidget {
  const _DropletPill({
    required this.fill,
    required this.isFull,
    required this.isGoalHit,
  });

  final double fill;
  final bool isFull;
  final bool isGoalHit;

  @override
  Widget build(BuildContext context) {
    final activeColor = isGoalHit
        ? WaterTrackerCard._waterGlow
        : WaterTrackerCard._waterLight;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: fill),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
      builder: (context, animatedFill, _) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          height: 22,
          decoration: BoxDecoration(
            color: AppColors.backgroundMid,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: isFull
                  ? activeColor.withAlpha(170)
                  : AppColors.borderDark,
            ),
            boxShadow: isFull
                ? [
                    BoxShadow(
                      color: activeColor.withAlpha(65),
                      blurRadius: 8,
                    ),
                  ]
                : null,
          ),
          clipBehavior: Clip.antiAlias,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: FractionallySizedBox(
              widthFactor: 1,
              heightFactor: animatedFill,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      WaterTrackerCard._waterBlue,
                      activeColor,
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WaterStepButton extends StatelessWidget {
  const _WaterStepButton({
    required this.label,
    required this.onPressed,
    required this.isPrimary,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;

    return Material(
      color: isPrimary
          ? WaterTrackerCard._waterBlue.withAlpha(enabled ? 46 : 20)
          : AppColors.backgroundMid,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onPressed,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isPrimary
                  ? WaterTrackerCard._waterLight.withAlpha(enabled ? 140 : 40)
                  : AppColors.borderDark,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: enabled
                  ? (isPrimary
                      ? WaterTrackerCard._waterLight
                      : AppColors.textPrimary)
                  : AppColors.textSecondary.withAlpha(110),
            ),
          ),
        ),
      ),
    );
  }
}
