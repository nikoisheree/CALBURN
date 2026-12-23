import 'dart:math' as math;

import 'package:calorie_track/domain/models/weight_entry.dart';
import 'package:calorie_track/ui/core/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;

class WeightTrendChart extends StatefulWidget {
  const WeightTrendChart({
    super.key,
    required this.entries,
    required this.targetWeightKg,
    this.height = 230,
  });

  final List<WeightEntry> entries;
  final double targetWeightKg;
  final double height;

  @override
  State<WeightTrendChart> createState() => _WeightTrendChartState();
}

class _WeightTrendChartState extends State<WeightTrendChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _drawController;
  late final Animation<double> _drawAnimation;
  int? _selectedIndex;

  static const double _leftPadding = 44.0;
  static const double _rightPadding = 16.0;
  static const double _topPadding = 20.0;
  static const double _bottomPadding = 28.0;

  @override
  void initState() {
    super.initState();
    _drawController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    _drawAnimation = CurvedAnimation(
      parent: _drawController,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void didUpdateWidget(covariant WeightTrendChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.entries.length != widget.entries.length ||
        (oldWidget.entries.isNotEmpty &&
            widget.entries.isNotEmpty &&
            (oldWidget.entries.first.id != widget.entries.first.id ||
                oldWidget.entries.last.id != widget.entries.last.id))) {
      _selectedIndex = null;
      _drawController
        ..reset()
        ..forward();
    } else if (_selectedIndex != null &&
        _selectedIndex! >= widget.entries.length) {
      _selectedIndex = null;
    }
  }

  @override
  void dispose() {
    _drawController.dispose();
    super.dispose();
  }

  int? _nearestIndex(double localX, double totalWidth) {
    final entries = widget.entries;
    if (entries.isEmpty) {
      return null;
    }
    if (entries.length == 1) {
      return 0;
    }
    final chartWidth = totalWidth - _leftPadding - _rightPadding;
    if (chartWidth <= 0) {
      return null;
    }
    final fraction = ((localX - _leftPadding) / chartWidth)
        .clamp(0.0, 1.0)
        .toDouble();
    return (fraction * (entries.length - 1)).round().clamp(
      0,
      entries.length - 1,
    );
  }

  void _handleScrub(Offset localPosition, double totalWidth) {
    final idx = _nearestIndex(localPosition.dx, totalWidth);
    if (idx != null && idx != _selectedIndex) {
      setState(() => _selectedIndex = idx);
    }
  }

  void _handleTap(Offset localPosition, double totalWidth) {
    final idx = _nearestIndex(localPosition.dx, totalWidth);
    if (idx == null) {
      return;
    }
    setState(() {
      _selectedIndex = _selectedIndex == idx ? null : idx;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.entries.isEmpty) {
      return SizedBox(
        height: widget.height,
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.show_chart_rounded,
                size: 42,
                color: AppColors.textSecondary,
              ),
              SizedBox(height: 8),
              Text(
                'No weight entries yet',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Log your weight to start tracking your trend.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final entries = widget.entries;
          final selected = _selectedIndex;

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (details) => _handleTap(details.localPosition, width),
            onHorizontalDragStart: (details) =>
                _handleScrub(details.localPosition, width),
            onHorizontalDragUpdate: (details) =>
                _handleScrub(details.localPosition, width),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedBuilder(
                  animation: _drawAnimation,
                  builder: (context, _) {
                    return CustomPaint(
                      size: Size(width, widget.height),
                      painter: _WeightTrendPainter(
                        entries: entries,
                        targetWeightKg: widget.targetWeightKg,
                        drawProgress: _drawAnimation.value,
                        selectedIndex: selected,
                        leftPadding: _leftPadding,
                        rightPadding: _rightPadding,
                        topPadding: _topPadding,
                        bottomPadding: _bottomPadding,
                      ),
                    );
                  },
                ),
                if (selected != null && selected < entries.length)
                  _buildTooltip(entries[selected], selected, width),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildTooltip(WeightEntry entry, int index, double totalWidth) {
    final chartWidth = totalWidth - _leftPadding - _rightPadding;
    final x = widget.entries.length == 1
        ? _leftPadding + chartWidth / 2
        : _leftPadding + (chartWidth * index / (widget.entries.length - 1));
    const tooltipWidth = 136.0;
    final left = (x - tooltipWidth / 2)
        .clamp(4.0, math.max(4.0, totalWidth - tooltipWidth - 4.0))
        .toDouble();
    final note = entry.note?.trim();
    final hasNote = note != null && note.isNotEmpty;

    return Positioned(
      left: left,
      top: 0,
      width: tooltipWidth,
      child: IgnorePointer(
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 160),
          opacity: 1,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.backgroundMid.withAlpha(242),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.primary.withAlpha(170),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withAlpha(65),
                  blurRadius: 12,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      '${entry.weightKg.toStringAsFixed(1)} kg',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      DateFormat('MMM d').format(entry.recordedAt),
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryLight,
                      ),
                    ),
                  ],
                ),
                if (hasNote) ...[
                  const SizedBox(height: 2),
                  Text(
                    note,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WeightTrendPainter extends CustomPainter {
  _WeightTrendPainter({
    required this.entries,
    required this.targetWeightKg,
    required this.drawProgress,
    required this.selectedIndex,
    required this.leftPadding,
    required this.rightPadding,
    required this.topPadding,
    required this.bottomPadding,
  });

  final List<WeightEntry> entries;
  final double targetWeightKg;
  final double drawProgress;
  final int? selectedIndex;
  final double leftPadding;
  final double rightPadding;
  final double topPadding;
  final double bottomPadding;

  @override
  void paint(Canvas canvas, Size size) {
    final chartWidth = size.width - leftPadding - rightPadding;
    final chartHeight = size.height - topPadding - bottomPadding;

    if (chartWidth <= 0 || chartHeight <= 0) {
      return;
    }

    var minVal = targetWeightKg;
    var maxVal = targetWeightKg;
    for (final entry in entries) {
      minVal = math.min(minVal, entry.weightKg);
      maxVal = math.max(maxVal, entry.weightKg);
    }

    final spread = maxVal - minVal;
    final padding = spread < 1.0 ? 1.5 : spread * 0.25;
    minVal -= padding;
    maxVal += padding;
    final range = (maxVal - minVal).abs() < 0.01 ? 1.0 : (maxVal - minVal);

    double yForValue(double value) {
      final normalized = (value - minVal) / range;
      return topPadding + chartHeight * (1 - normalized);
    }

    double xForIndex(int index) {
      if (entries.length == 1) {
        return leftPadding + chartWidth / 2;
      }
      return leftPadding + (chartWidth * index / (entries.length - 1));
    }

    // Horizontal grid lines + y-axis labels
    final gridPaint = Paint()
      ..color = AppColors.borderDark
      ..strokeWidth = 1;

    const steps = 3;
    for (var i = 0; i <= steps; i++) {
      final val = minVal + (range * i / steps);
      final y = yForValue(val);
      canvas.drawLine(
        Offset(leftPadding, y),
        Offset(size.width - rightPadding, y),
        gridPaint,
      );

      final textPainter = TextPainter(
        text: TextSpan(
          text: val.toStringAsFixed(1),
          style: const TextStyle(
            fontSize: 10,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      textPainter.paint(
        canvas,
        Offset(leftPadding - textPainter.width - 8, y - textPainter.height / 2),
      );
    }

    // Dashed target line
    final targetY = yForValue(targetWeightKg);
    final targetPaint = Paint()
      ..color = AppColors.carbs.withAlpha(190)
      ..strokeWidth = 1.5;
    const dashWidth = 6.0;
    const dashGap = 4.0;
    var currentX = leftPadding;
    while (currentX < size.width - rightPadding) {
      final endX = math.min(currentX + dashWidth, size.width - rightPadding);
      canvas.drawLine(
        Offset(currentX, targetY),
        Offset(endX, targetY),
        targetPaint,
      );
      currentX += dashWidth + dashGap;
    }

    // Line points
    final points = <Offset>[];
    for (var i = 0; i < entries.length; i++) {
      points.add(Offset(xForIndex(i), yForValue(entries[i].weightKg)));
    }

    // Animated clip for left-to-right draw + fading fill
    if (points.length >= 2) {
      canvas.save();
      final clipRight = leftPadding + (chartWidth * drawProgress);
      canvas.clipRect(
        Rect.fromLTRB(
          leftPadding - 6,
          topPadding - 10,
          clipRight + 6,
          topPadding + chartHeight + 10,
        ),
      );

      final fillPath = Path()
        ..moveTo(points.first.dx, topPadding + chartHeight);
      for (final point in points) {
        fillPath.lineTo(point.dx, point.dy);
      }
      fillPath
        ..lineTo(points.last.dx, topPadding + chartHeight)
        ..close();

      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.primary.withAlpha((82 * drawProgress).round()),
            AppColors.primary.withAlpha(0),
          ],
        ).createShader(
          Rect.fromLTWH(leftPadding, topPadding, chartWidth, chartHeight),
        );

      canvas.drawPath(fillPath, fillPaint);

      final linePath = Path()..moveTo(points.first.dx, points.first.dy);
      for (var i = 1; i < points.length; i++) {
        linePath.lineTo(points[i].dx, points[i].dy);
      }

      // Subtle glowing stroke behind line
      final glowPaint = Paint()
        ..color = AppColors.primary.withAlpha(85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      canvas.drawPath(linePath, glowPaint);

      final linePaint = Paint()
        ..shader = const LinearGradient(
          colors: [
            AppColors.primaryDark,
            AppColors.primary,
            AppColors.emberGold,
          ],
        ).createShader(
          Rect.fromLTWH(leftPadding, topPadding, chartWidth, chartHeight),
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      canvas.drawPath(linePath, linePaint);
      canvas.restore();
    }

    // Active scrub crosshair
    if (selectedIndex != null && selectedIndex! < points.length) {
      final sel = points[selectedIndex!];
      final guidePaint = Paint()
        ..color = AppColors.primaryLight.withAlpha(110)
        ..strokeWidth = 1.2;
      var y = topPadding;
      while (y < topPadding + chartHeight) {
        final endY = math.min(y + 4.0, topPadding + chartHeight);
        canvas.drawLine(Offset(sel.dx, y), Offset(sel.dx, endY), guidePaint);
        y += 8.0;
      }
    }

    // Data point dots
    final revealThreshold = leftPadding + (chartWidth * drawProgress);
    for (var i = 0; i < points.length; i++) {
      final pt = points[i];
      if (points.length > 1 && pt.dx > revealThreshold + 4) {
        continue;
      }
      final isLatest = i == points.length - 1;
      final isSelected = i == selectedIndex;

      if (isSelected || isLatest) {
        canvas.drawCircle(
          pt,
          isSelected ? 10 : 8,
          Paint()
            ..color = (isSelected ? AppColors.emberGold : AppColors.primary)
                .withAlpha(isSelected ? 80 : 50),
        );
      }

      canvas.drawCircle(
        pt,
        isSelected ? 6.2 : (isLatest ? 5.6 : 3.8),
        Paint()..color = AppColors.surfaceDark,
      );
      canvas.drawCircle(
        pt,
        isSelected ? 4.4 : (isLatest ? 3.8 : 2.6),
        Paint()
          ..color = isSelected
              ? AppColors.emberGold
              : (isLatest ? AppColors.primaryLight : AppColors.primary),
      );
    }

    // X-axis date labels (first, middle if enough, last)
    final dateFmt = DateFormat('MMM d');
    final labelIndices = <int>{0, entries.length - 1};
    if (entries.length >= 4) {
      labelIndices.add(entries.length ~/ 2);
    }
    for (final idx in labelIndices) {
      final label = dateFmt.format(entries[idx].recordedAt);
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            fontSize: 10,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final dx = (xForIndex(idx) - tp.width / 2)
          .clamp(leftPadding - 6, size.width - tp.width)
          .toDouble();
      tp.paint(canvas, Offset(dx, topPadding + chartHeight + 10));
    }
  }

  @override
  bool shouldRepaint(covariant _WeightTrendPainter oldDelegate) {
    return oldDelegate.entries != entries ||
        oldDelegate.targetWeightKg != targetWeightKg ||
        oldDelegate.drawProgress != drawProgress ||
        oldDelegate.selectedIndex != selectedIndex;
  }
}
