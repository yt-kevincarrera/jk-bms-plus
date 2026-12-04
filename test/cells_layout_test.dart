import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jk_bms/l10n/app_localizations.dart';
import 'package:jk_bms/src/ble/simulator/jk_frame_builder.dart';
import 'package:jk_bms/src/bms_service.dart';
import 'package:jk_bms/src/ui/tabs/cells_tab.dart';
import 'package:jk_bms/src/ui/theme.dart';
import 'package:jk_bms/src/ui/widgets/cell_deviation.dart';

import 'fixtures/captured_frames.dart';
import 'support/fakes.dart';

/// 20 cells within 2 mV of each other; [weakCell] (1-based) 19 mV low.
List<double> _cells({int? weakCell}) => [
  for (var i = 1; i <= 20; i++)
    i == weakCell ? 3.670 : 3.688 + (i * 7 % 3) * 0.001,
];

Future<BmsService> _service(WidgetTester tester, List<double> cells) async {
  final link = FakeLink();
  final service = (await tester.runAsync(() async {
    final service = BmsService(
      transport: link,
      locationFactory: StubLocation.new,
    );
    await service.connect('AA:BB', name: 'JK');
    service.applySettings(haptics: false, rawFrames: false, autoTrip: false);
    await link.deliver(deviceInfoFrames[1]);
    await link.deliver(
      const JkFrameBuilder().cellInfo(
        counter: 40,
        cellVoltages: cells,
        cellResistances: List.filled(20, 0.0021),
        packVoltage: 73.8,
        current: 0,
        temperatures: const [30.0, 29.0],
        mosfetTemp: 31,
        soc: 48,
        soh: 97,
        remainingCapacityAh: 21.6,
        nominalCapacityAh: 45,
        cycleCount: 63,
        cycleCapacityAh: 2843.5,
        balancingAction: 0,
        balanceCurrent: 0,
        chargeMosfetOn: true,
        dischargeMosfetOn: true,
        errorBitmask: 0,
        totalRuntimeSeconds: 14400,
      ),
    );
    return service;
  }))!;
  addTearDown(service.dispose);
  return service;
}

Future<void> _pump(WidgetTester tester, BmsService service) async {
  tester.view.physicalSize = const Size(390, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.build(),
      locale: const Locale('es'),
      localizationsDelegates: AppL10n.localizationsDelegates,
      supportedLocales: AppL10n.supportedLocales,
      home: Scaffold(
        body: CellsTab(service: service, snapshot: service.lastSnapshot),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  final p = AppTheme.palette(Brightness.dark);

  testWidgets('one cell out of line: one amber bar, one amber value, named', (
    tester,
  ) async {
    final service = await _service(tester, _cells(weakCell: 14));
    await _pump(tester, service);

    expect(find.text('Vigilar celda 14'), findsOneWidget);
    // Delta in mV (3.690 - 3.670), as a large reading; cell 20's own label
    // is the other "20" on screen.
    expect(
      find.byWidgetPredicate(
        (w) => w is Text && w.data == '20' && (w.style?.fontSize ?? 0) > 30,
      ),
      findsOneWidget,
    );
    expect(find.text('mV'), findsOneWidget);

    final chart = tester.widget<CellDeviationChart>(
      find.byType(CellDeviationChart),
    );
    final colours = [
      for (var i = 0; i < chart.volts.length; i++) chart.colourFor(p, i),
    ];
    expect(colours.where((c) => c == p.watch), hasLength(1));
    expect(colours[13], p.watch);

    final value = tester.widget<Text>(find.text('3.670'));
    expect(value.style?.color, p.watch);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cells in line: no amber anywhere and nothing to watch', (
    tester,
  ) async {
    final service = await _service(tester, _cells());
    await _pump(tester, service);

    expect(find.textContaining('Vigilar'), findsNothing);
    final chart = tester.widget<CellDeviationChart>(
      find.byType(CellDeviationChart),
    );
    for (var i = 0; i < chart.volts.length; i++) {
      expect(chart.colourFor(p, i), isNot(p.watch));
      expect(chart.colourFor(p, i), isNot(p.bad));
    }
    // The cells are a plain table: no boxed tiles.
    expect(find.byType(CellTable), findsOneWidget);
  });
}
