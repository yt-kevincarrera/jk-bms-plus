import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// How far from the pack average a cell has to sit before it is worth a
/// look, in volts. Below it, being the highest or lowest cell is not news.
const double cellWatchDeviation = 0.015;

/// Past this a cell is a problem, not a curiosity.
const double cellBadDeviation = 0.035;

/// How far each cell sits from the pack average, as thin bars around a
/// midline. Cells in line read as faint ticks; only a cell past [watchVolts]
/// earns amber, and past [badVolts] red, so the one worth a look is found
/// without reading a number.
class CellDeviationChart extends StatelessWidget {
  const CellDeviationChart({
    required this.volts,
    required this.average,
    required this.watchVolts,
    required this.badVolts,
    this.height = 88,
    super.key,
  });

  final List<double> volts;
  final double average;
  final double watchVolts;
  final double badVolts;
  final double height;

  /// Full deflection, either side of the midline.
  static const double fullScale = 0.040;

  Color colourFor(AppPalette p, int i) {
    final d = (volts[i] - average).abs();
    if (d > badVolts) return p.bad;
    if (d > watchVolts) return p.watch;
    return p.textFaint;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.colors;
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: _DeviationPainter(
            deviations: [for (final v in volts) v - average],
            colours: [for (var i = 0; i < volts.length; i++) colourFor(p, i)],
            midline: p.hairline,
          ),
        ),
      ),
    );
  }
}

class _DeviationPainter extends CustomPainter {
  const _DeviationPainter({
    required this.deviations,
    required this.colours,
    required this.midline,
  });
  final List<double> deviations;
  final List<Color> colours;
  final Color midline;

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.height / 2;
    canvas.drawLine(
      Offset(0, mid),
      Offset(size.width, mid),
      Paint()
        ..color = midline
        ..strokeWidth = 1,
    );
    if (deviations.isEmpty) return;
    const gap = 4.0;
    final step = (size.width + gap) / deviations.length;
    final width = math.max(1.0, step - gap);
    for (var i = 0; i < deviations.length; i++) {
      final f = (deviations[i] / CellDeviationChart.fullScale).clamp(-1.0, 1.0);
      // A cell right on the average still gets a tick, so the count reads.
      final h = math.max(2.0, f.abs() * (mid - 2));
      final top = f >= 0 ? mid - h : mid;
      canvas.drawRect(
        Rect.fromLTWH(i * step, top, width, h),
        Paint()..color = colours[i],
      );
    }
  }

  @override
  bool shouldRepaint(_DeviationPainter old) =>
      old.deviations != deviations ||
      old.colours != colours ||
      old.midline != midline;
}

/// Every cell's voltage as a plain table: number, value, and the lead
/// resistance where the BMS reports one. No boxes; a hairline under each row.
class CellTable extends StatelessWidget {
  const CellTable({
    required this.volts,
    required this.colours,
    this.balancing = const [],
    this.resistances,
    super.key,
  });

  final List<double> volts;

  /// One per cell, already resolved: ink unless the cell earned a colour.
  final List<Color> colours;
  final List<bool> balancing;
  final List<double>? resistances;

  @override
  Widget build(BuildContext context) {
    final p = context.colors;
    final large = MediaQuery.textScalerOf(context).scale(16) > 23;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = (constraints.maxWidth / (large ? 150 : 84))
            .floor()
            .clamp(1, 6);
        final width = constraints.maxWidth / columns;
        return Wrap(
          children: [
            for (var i = 0; i < volts.length; i++)
              Container(
                width: width,
                padding: const EdgeInsets.fromLTRB(0, 8, 8, 8),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: p.hairline)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Text(
                          '${i + 1}',
                          style: TextStyle(
                            fontSize: 11,
                            color: p.textFaint,
                            fontFeatures: AppTheme.tabular,
                          ),
                        ),
                        if (i < balancing.length && balancing[i]) ...[
                          const SizedBox(width: 4),
                          Icon(Icons.bolt, size: 12, color: p.textSecondary),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        volts[i].toStringAsFixed(3),
                        style: AppTheme.readout(21, color: colours[i]),
                      ),
                    ),
                    if (resistances case final r? when i < r.length)
                      Text(
                        '${(r[i] * 1000).toStringAsFixed(1)} mΩ',
                        style: TextStyle(
                          fontSize: 11,
                          color: p.textFaint,
                          fontFeatures: AppTheme.tabular,
                        ),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
