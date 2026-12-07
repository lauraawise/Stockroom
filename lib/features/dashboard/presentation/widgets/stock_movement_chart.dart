import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/dashboard_data.dart';

/// Grafik pergerakan stok masuk & keluar berbasis data aktual dari API.
class StockMovementChart extends StatelessWidget {
  const StockMovementChart({super.key, required this.points});

  final List<StockMovementPoint> points;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return const SizedBox(
        height: 165,
        child: Center(
          child: Text(
            'Belum ada data pergerakan pada periode ini.',
            style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
          ),
        ),
      );
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 170,
          child: CustomPaint(
            painter: _StockMovementPainter(points: points, isDark: isDark),
            child: const SizedBox.expand(),
          ),
        ),
        const SizedBox(height: 10),
        const Wrap(
          spacing: 18,
          children: [
            _ChartLegend(color: AppColors.accent, label: 'Stok Masuk'),
            _ChartLegend(color: AppColors.warning, label: 'Stok Keluar'),
          ],
        ),
      ],
    );
  }
}

class _ChartLegend extends StatelessWidget {
  const _ChartLegend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _StockMovementPainter extends CustomPainter {
  _StockMovementPainter({required this.points, required this.isDark});

  final List<StockMovementPoint> points;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 32.0;
    const right = 8.0;
    const top = 10.0;
    const bottom = 24.0;

    final w = math.max(10.0, size.width - left - right);
    final h = math.max(10.0, size.height - top - bottom);

    final rawMax = points.fold<int>(
      0,
      (prev, e) => math.max(prev, math.max(e.stockIn, e.stockOut)),
    );
    final maxValue = math.max(10, ((rawMax / 5).ceil()) * 5);

    final gridPaint = Paint()
      ..color = isDark ? const Color(0xFF273854) : const Color(0xFFEDF0F4)
      ..strokeWidth = 1;

    final labelColor = isDark ? AppColors.darkTextSecondary : AppColors.textMuted;

    for (var i = 0; i < 4; i++) {
      final y = top + h * i / 3;
      canvas.drawLine(Offset(left, y), Offset(size.width - right, y), gridPaint);
      final tickVal = (maxValue * (3 - i) / 3).round();
      final tp = TextPainter(
        text: TextSpan(
          text: '$tickVal',
          style: TextStyle(fontSize: 9.5, color: labelColor),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - 5));
    }

    final step = points.length <= 8 ? 1 : (points.length / 6).ceil();
    for (var i = 0; i < points.length; i++) {
      if (i % step != 0 && i != points.length - 1) continue;
      final x = points.length == 1
          ? left + w / 2
          : left + w * i / (points.length - 1);
      final tp = TextPainter(
        text: TextSpan(
          text: points[i].label,
          style: TextStyle(fontSize: 9.5, color: labelColor),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x - tp.width / 2, size.height - 16));
    }

    final inValues = points.map((p) => p.stockIn.toDouble()).toList();
    final outValues = points.map((p) => p.stockOut.toDouble()).toList();

    _drawSeries(canvas, inValues, left, top, w, h, maxValue.toDouble(), AppColors.accent, fillArea: true);
    _drawSeries(canvas, outValues, left, top, w, h, maxValue.toDouble(), AppColors.warning, fillArea: false);
  }

  void _drawSeries(
    Canvas canvas,
    List<double> values,
    double left,
    double top,
    double width,
    double height,
    double maxValue,
    Color color, {
    required bool fillArea,
  }) {
    if (values.isEmpty) return;

    final offsets = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final x = values.length == 1
          ? left + width / 2
          : left + width * i / (values.length - 1);
      final y = top + height * (1 - (values[i] / maxValue).clamp(0.0, 1.0));
      offsets.add(Offset(x, y));
    }

    final path = Path()..moveTo(offsets.first.dx, offsets.first.dy);
    for (var i = 1; i < offsets.length; i++) {
      final midX = (offsets[i - 1].dx + offsets[i].dx) / 2;
      path.cubicTo(
        midX,
        offsets[i - 1].dy,
        midX,
        offsets[i].dy,
        offsets[i].dx,
        offsets[i].dy,
      );
    }

    if (fillArea && offsets.length > 1) {
      final areaPath = Path.from(path)
        ..lineTo(offsets.last.dx, top + height)
        ..lineTo(offsets.first.dx, top + height)
        ..close();
      final shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withValues(alpha: 0.18),
          color.withValues(alpha: 0.01),
        ],
      ).createShader(Rect.fromLTWH(left, top, width, height));
      canvas.drawPath(areaPath, Paint()..shader = shader);
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = 2.4
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    for (final pt in offsets) {
      canvas.drawCircle(pt, 3.2, Paint()..color = isDark ? AppColors.darkSurface : Colors.white);
      canvas.drawCircle(pt, 2.2, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _StockMovementPainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.isDark != isDark;
}
