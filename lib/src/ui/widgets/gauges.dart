import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// The charge gauge: a thick arc that reads at a glance from a phone mount.
///
/// An arc rather than a bar because peripheral vision reads a filled angle far
/// faster than it reads a number, and this is the one figure you glance at
/// while moving.
class SocGauge extends StatelessWidget {
  const SocGauge({
    required this.soc,
    required this.color,
    required this.centreLabel,
    required this.centreValue,
    this.subtitle,
    this.note,
    this.size = 180,
    super.key,
  });

  /// 0 to 100.
  final double soc;
  final Color color;
  final String centreLabel;
  final String centreValue;
  final String? subtitle;

  /// A caveat about the reading itself, shown under it in the watch colour.
  ///
  /// The percentage is the one figure on this screen nobody measures, and a
  /// gauge that looks the same whether or not it can be believed teaches
  /// people to believe it always.
  final String? note;

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 0.78,
      child: CustomPaint(
        painter: _ArcPainter(
          fraction: (soc / 100).clamp(0.0, 1.0),
          color: AppTheme.resolve(context, color),
          track: context.colors.surfaceHigh,
        ),
        child: Padding(
          padding: EdgeInsets.only(top: size * 0.20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                centreValue,
                style: AppTheme.readout(
                  size * 0.30,
                  color: context.colors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(centreLabel.toUpperCase(), style: AppTheme.caption(context)),
              if (subtitle != null) ...[
                const SizedBox(height: 6),
                Text(
                  subtitle!,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: context.colors.textFaint,
                  ),
                ),
              ],
              if (note != null) ...[
                const SizedBox(height: 4),
                Text(
                  note!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.25,
                    color: context.colors.watch,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  _ArcPainter({
    required this.fraction,
    required this.color,
    required this.track,
  });

  final double fraction;
  final Color color;
  final Color track;

  /// Leaves a gap at the bottom so the arc reads as a dial, not a ring.
  static const double _startAngle = math.pi * 0.78;
  static const double _sweep = math.pi * 1.44;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.075;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.width - stroke,
    );

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = this.track;

    final fill = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = color;

    canvas.drawArc(rect, _startAngle, _sweep, false, track);
    if (fraction > 0.005) {
      canvas.drawArc(rect, _startAngle, _sweep * fraction, false, fill);
    }
  }

  @override
  bool shouldRepaint(_ArcPainter old) =>
      old.fraction != fraction || old.color != color || old.track != track;
}

/// A compact line of recent values, for showing shape rather than magnitude.
class Sparkline extends StatelessWidget {
  const Sparkline({
    required this.values,
    required this.color,
    this.height = 44,
    this.fillBelow = true,
    this.baselineAtZero = true,
    super.key,
  });

  final List<double> values;
  final Color color;
  final double height;
  final bool fillBelow;

  /// When true the vertical scale includes zero, so a line hovering just above
  /// nothing does not get stretched into looking dramatic.
  final bool baselineAtZero;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _SparklinePainter(
          values: values,
          color: color,
          fillBelow: fillBelow,
          baselineAtZero: baselineAtZero,
        ),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  _SparklinePainter({
    required this.values,
    required this.color,
    required this.fillBelow,
    required this.baselineAtZero,
  });

  final List<double> values;
  final Color color;
  final bool fillBelow;
  final bool baselineAtZero;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;

    var minV = values.reduce(math.min);
    var maxV = values.reduce(math.max);
    if (baselineAtZero) {
      minV = math.min(minV, 0);
      maxV = math.max(maxV, 0);
    }
    if ((maxV - minV).abs() < 1e-9) {
      minV -= 1;
      maxV += 1;
    }

    double y(double v) =>
        size.height - ((v - minV) / (maxV - minV)) * size.height;
    double x(int i) => i / (values.length - 1) * size.width;

    final path = Path()..moveTo(x(0), y(values.first));
    for (var i = 1; i < values.length; i++) {
      path.lineTo(x(i), y(values[i]));
    }

    if (fillBelow) {
      final area = Path.from(path)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              color.withValues(alpha: 0.28),
              color.withValues(alpha: 0.0),
            ],
          ).createShader(Offset.zero & size),
      );
    }

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_SparklinePainter old) =>
      old.values != values || old.color != color;
}
