import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme.dart';
import 'common.dart';

/// Instrument typography without a container or an extra label.
class InstrumentReading extends StatelessWidget {
  const InstrumentReading(
    this.value, {
    this.unit,
    this.size = 32,
    this.color,
    this.alignment = WrapAlignment.start,
    super.key,
  });
  final String value;
  final String? unit;
  final double size;
  final Color? color;
  final WrapAlignment alignment;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      // Stack the surrounding layout first, then fit oversized display digits
      // as one reading. A wrapped "12.8 / 0" changes how the value is read.
      final painter = TextPainter(
        text: TextSpan(
          text: value,
          style: AppTheme.readout(size, color: color),
        ),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      final width = painter.width;
      painter.dispose();
      final fittedSize =
          constraints.maxWidth.isFinite &&
              width > constraints.maxWidth &&
              width > 0
          ? size * math.max(1, constraints.maxWidth - 2) / width
          : size;
      return Wrap(
        alignment: alignment,
        spacing: 5,
        crossAxisAlignment: WrapCrossAlignment.end,
        children: [
          Text(
            value,
            softWrap: false,
            style: AppTheme.readout(fittedSize, color: color),
          ),
          if (unit != null)
            Padding(
              padding: EdgeInsets.only(bottom: size * .09),
              child: Text(
                unit!,
                style: TextStyle(
                  fontSize: math.max(12, math.min(22, size * .28)),
                  color: context.colors.textSecondary,
                ),
              ),
            ),
        ],
      );
    },
  );
}

/// The main instrument's place on a screen. Open space, not a box: size and
/// spacing give it its rank, and a hairline closes a group where one is
/// needed.
class CockpitPanel extends StatelessWidget {
  const CockpitPanel({
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
    super.key,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => Padding(padding: padding, child: child);
}

@immutable
class TelemetryDatum {
  const TelemetryDatum(
    this.label,
    this.value, {
    this.unit,
    this.color,
    this.note,
    this.noteColor,
  });
  final String label;
  final String value;
  final String? unit;
  final Color? color;
  final String? note;

  /// Only for a note that reports a state (watch, bad); plain notes are ink-2.
  final Color? noteColor;
}

class TelemetryStrip extends StatelessWidget {
  const TelemetryStrip({
    required this.items,
    this.size = 32,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    super.key,
  });
  final List<TelemetryDatum> items;
  final double size;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => items.isEmpty
      ? const SizedBox.shrink()
      : Padding(
          padding: padding,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final large = MediaQuery.textScalerOf(context).scale(16) > 23;
              final columns = large
                  ? 1
                  : math.min(items.length, constraints.maxWidth < 280 ? 2 : 3);
              final width =
                  (constraints.maxWidth - 16 * (columns - 1)) / columns;
              return DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: context.colors.hairline),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Wrap(
                    spacing: 16,
                    runSpacing: 18,
                    children: [
                      for (final item in items)
                        SizedBox(
                          width: width,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.label,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: context.colors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 7),
                              InstrumentReading(
                                item.value,
                                unit: item.unit,
                                size: size,
                                color: item.color,
                              ),
                              if (item.note != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  item.note!,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: item.noteColor == null
                                        ? FontWeight.w400
                                        : FontWeight.w600,
                                    color:
                                        item.noteColor ??
                                        context.colors.textSecondary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
}

/// The two figures a rider glances at: how fast, and how far is left. Equal
/// weight, side by side, so range is never the small print under speed;
/// stacked once large text would crowd them.
class RideHeadline extends StatelessWidget {
  const RideHeadline({
    required this.speedLabel,
    required this.speed,
    required this.rangeLabel,
    required this.range,
    this.rangeNote,
    this.speedAvailable = true,
    this.rangeAvailable = true,
    super.key,
  });

  final String speedLabel;
  final String speed;
  final String rangeLabel;
  final String range;

  /// The band, or why there is none yet.
  final String? rangeNote;
  final bool speedAvailable;
  final bool rangeAvailable;

  @override
  Widget build(BuildContext context) {
    final p = context.colors;
    Widget half(
      String label,
      String value,
      String unit,
      bool live,
      String? note,
    ) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Caption(label),
        const SizedBox(height: 4),
        InstrumentReading(
          value,
          size: 84,
          color: live ? p.textPrimary : p.textSecondary,
        ),
        Text(
          unit,
          style: TextStyle(
            fontSize: 12,
            letterSpacing: 1.2,
            color: p.textSecondary,
          ),
        ),
        if (note != null) ...[
          const SizedBox(height: 4),
          Text(
            note,
            style: TextStyle(fontSize: 13, height: 1.3, color: p.textSecondary),
          ),
        ],
      ],
    );
    final left = half(speedLabel, speed, 'km/h · GPS', speedAvailable, null);
    final right = half(rangeLabel, range, 'km', rangeAvailable, rangeNote);
    final large = MediaQuery.textScalerOf(context).scale(16) > 23;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
      child: large
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [left, const SizedBox(height: 16), right],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: left),
                const SizedBox(width: 16),
                Expanded(child: right),
              ],
            ),
    );
  }
}

class ChargeJourney extends StatelessWidget {
  const ChargeJourney({
    required this.startLabel,
    required this.endLabel,
    required this.start,
    required this.end,
    super.key,
  });
  final String startLabel, endLabel, start, end;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6, bottom: 16),
    child: LayoutBuilder(
      builder: (context, constraints) {
        Widget endpoint(String label, String value) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: context.colors.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            InstrumentReading(
              value,
              unit: '%',
              size: 44,
              color: context.colors.good,
            ),
          ],
        );
        if (MediaQuery.textScalerOf(context).scale(16) > 23) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              endpoint(startLabel, start),
              const SizedBox(height: 12),
              endpoint(endLabel, end),
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: endpoint(startLabel, start)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Icon(
                Icons.east,
                size: 24,
                color: context.colors.textSecondary,
              ),
            ),
            Expanded(child: endpoint(endLabel, end)),
          ],
        );
      },
    ),
  );
}
