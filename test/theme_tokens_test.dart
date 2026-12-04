import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jk_bms/src/ui/theme.dart';

/// WCAG 2 contrast ratio between two opaque colours.
double contrast(Color a, Color b) {
  double channel(double c) =>
      c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  double luminance(Color c) =>
      0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
  final la = luminance(a), lb = luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  for (final brightness in Brightness.values) {
    group('$brightness palette', () {
      final p = AppTheme.palette(brightness);

      test('the brand accent is the primary colour', () {
        expect(p.scheme.primary, p.volt);
        expect(
          p.volt,
          brightness == Brightness.dark
              ? const Color(0xFFD4F53C)
              : const Color(0xFF141414),
        );
      });

      test('a normal state is ink, never the brand accent', () {
        expect(p.good, p.textPrimary);
        // In light mode the accent is ink itself, so only dark can differ.
        if (brightness == Brightness.dark) expect(p.good, isNot(p.volt));
        expect(p.cool, p.textPrimary);
      });

      test('surfaces carry no hue', () {
        for (final c in [p.surface, p.surfaceRaised, p.hairline]) {
          final spread = [c.r, c.g, c.b].reduce(math.max) -
              [c.r, c.g, c.b].reduce(math.min);
          expect(spread, lessThan(0.03), reason: '$c is tinted');
        }
      });

      test('small text reads at 4.5:1 or better', () {
        expect(contrast(p.textFaint, p.surface), greaterThanOrEqualTo(4.5));
        expect(contrast(p.textSecondary, p.surface), greaterThanOrEqualTo(4.5));
        expect(contrast(p.onVolt, p.volt), greaterThanOrEqualTo(4.5));
        expect(contrast(p.cold, p.surface), greaterThanOrEqualTo(4.5));
      });

      test('status colours stand out from the background', () {
        expect(contrast(p.watch, p.surface), greaterThanOrEqualTo(3));
        expect(contrast(p.bad, p.surface), greaterThanOrEqualTo(3));
      });
    });
  }

  test('readings are upright', () {
    expect(AppTheme.readout(20).fontStyle, isNot(FontStyle.italic));
  });

  test('the interface face is Barlow', () {
    expect(AppTheme.build().textTheme.bodyMedium?.fontFamily, 'Barlow');
  });
}
