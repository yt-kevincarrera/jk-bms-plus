import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jk_bms/src/ui/theme.dart';
import 'package:jk_bms/src/ui/widgets/common.dart';
import 'package:jk_bms/src/ui/widgets/cockpit.dart';
import 'package:jk_bms/src/ui/widgets/instruments.dart';

Widget _host(Widget child, {Brightness brightness = Brightness.dark}) =>
    MaterialApp(
      theme: AppTheme.build(brightness: brightness),
      home: Scaffold(body: child),
    );

void main() {
  group('energy bar', () {
    final p = AppTheme.palette(Brightness.dark);

    test('fills in volt while there is charge to spare', () {
      expect(ChargeSegments.fillFor(p, 48), p.volt);
      expect(ChargeSegments.fillFor(p, 16), p.volt);
    });

    test('turns amber at the low-charge threshold', () {
      expect(ChargeSegments.fillFor(p, 15), p.watch);
      expect(ChargeSegments.fillFor(p, 12), p.watch);
    });

    test('turns red at the critical threshold', () {
      expect(ChargeSegments.fillFor(p, 7), p.bad);
      expect(ChargeSegments.fillFor(p, 3), p.bad);
    });

    test('follows the rider\'s own thresholds', () {
      expect(ChargeSegments.fillFor(p, 25, low: 30, critical: 10), p.watch);
    });
  });

  testWidgets('a normal status line is quiet ink-2, not a colour', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const StatusBand(health: PackHealth.good, message: 'Todo en orden')),
    );
    final text = tester.widget<Text>(find.text('Todo en orden'));
    expect(
      text.style?.color,
      AppTheme.palette(Brightness.dark).textSecondary,
    );
  });

  testWidgets('a warning status line keeps its amber', (tester) async {
    await tester.pumpWidget(
      _host(const StatusBand(health: PackHealth.watch, message: 'Vigilar')),
    );
    final text = tester.widget<Text>(find.text('Vigilar'));
    expect(text.style?.color, AppTheme.palette(Brightness.dark).watch);
  });

  testWidgets('the main instrument sits in open space, not a box', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const CockpitPanel(child: Text('x'))));
    final boxes = tester.widgetList<DecoratedBox>(
      find.ancestor(of: find.text('x'), matching: find.byType(DecoratedBox)),
    );
    for (final box in boxes) {
      final d = box.decoration;
      if (d is BoxDecoration) {
        expect(d.border, isNull);
        expect(d.color, isNull);
      }
    }
  });

  for (final brightness in Brightness.values) {
    test('the selected tab is marked by a volt bar in $brightness', () {
      final theme = AppTheme.build(brightness: brightness);
      final nav = theme.navigationBarTheme;
      // The shape paints the bar; the fill stays clear (see TopBarIndicator).
      expect(
        (nav.indicatorShape! as TopBarIndicator).color,
        AppTheme.palette(brightness).volt,
      );
    });
  }

  test('a selected chip is a neutral surface, not an accent', () {
    final theme = AppTheme.build();
    final p = AppTheme.palette(Brightness.dark);
    expect(theme.colorScheme.secondaryContainer, p.surfaceHigh);
    expect(theme.chipTheme.showCheckmark, isFalse);
    // Material tints a chip's icon with primary, which is volt here.
    expect(theme.chipTheme.iconTheme?.color, p.textSecondary);
  });
}
