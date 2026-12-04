import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jk_bms/src/ui/theme.dart';
import 'package:jk_bms/src/ui/widgets/instruments.dart';

Widget _range({String? note}) => MaterialApp(
  theme: AppTheme.build(),
  home: Scaffold(
    body: SingleChildScrollView(
      child: RangeInstrument(
        rangeLabel: 'Autonomía actual estimada',
        rangeValue: '49',
        soc: 48,
        socLabel: 'Carga',
        band: 'entre 44 y 54 km · 31 Wh/km',
        capacity: '21.6 Ah',
        note: note,
      ),
    ),
  ),
);

void main() {
  testWidgets('range first, then the energy bar, then charge and amp-hours', (
    tester,
  ) async {
    await tester.pumpWidget(_range());
    final range = tester.getTopLeft(find.text('49')).dy;
    final bar = tester.getTopLeft(find.byType(ChargeSegments)).dy;
    final soc = tester.getTopLeft(find.text('48')).dy;
    final ah = tester.getTopLeft(find.text('21.6 Ah')).dy;
    expect(range, lessThan(bar));
    expect(bar, lessThan(soc));
    // Charge and amp-hours share the line under the bar.
    expect((soc - ah).abs(), lessThan(24));
    expect(
      tester.getTopLeft(find.text('21.6 Ah')).dx,
      greaterThan(tester.getTopLeft(find.text('48')).dx + 100),
    );
  });

  testWidgets('the provenance label stays in full', (tester) async {
    await tester.pumpWidget(_range());
    expect(find.text('Autonomía actual estimada'), findsOneWidget);
    expect(find.text('entre 44 y 54 km · 31 Wh/km'), findsOneWidget);
  });

  testWidgets('a drift note sits under the charge line, in amber', (
    tester,
  ) async {
    await tester.pumpWidget(_range(note: 'El SOC va adelantado'));
    final note = tester.widget<Text>(find.text('El SOC va adelantado'));
    expect(note.style?.color, AppTheme.palette(Brightness.dark).watch);
    expect(
      tester.getTopLeft(find.text('El SOC va adelantado')).dy,
      greaterThan(tester.getTopLeft(find.text('21.6 Ah')).dy),
    );
  });
}
