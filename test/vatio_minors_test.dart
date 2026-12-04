import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jk_bms/l10n/app_localizations.dart';
import 'package:jk_bms/src/app_settings.dart';
import 'package:jk_bms/src/ble/simulator/jk_frame_builder.dart';
import 'package:jk_bms/src/bms_service.dart';
import 'package:jk_bms/src/metrics/range_estimator.dart';
import 'package:jk_bms/src/ui/tabs/now_tab.dart';
import 'package:jk_bms/src/ui/theme.dart';
import 'package:jk_bms/src/ui/widgets/instruments.dart';

import 'fixtures/captured_frames.dart';
import 'support/fakes.dart';

final _dark = AppTheme.palette(Brightness.dark);

Future<BmsService> _service(WidgetTester tester, {bool riding = false}) async {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMessageHandler(
        'dev.flutter.pigeon.wakelock_plus_platform_interface.WakelockPlusApi.toggle',
        (_) async => const StandardMessageCodec().encodeMessage(<Object?>[]),
      );
  final link = FakeLink();
  final service = (await tester.runAsync(() async {
    final service = BmsService(
      transport: link,
      locationFactory: StubLocation.new,
    );
    await service.connect('AA:BB', name: 'JK');
    service.applySettings(haptics: false, rawFrames: false, autoTrip: false);
    service.rangeEstimator = RangeEstimator(learnedWhPerKm: 31, learnedKm: 244);
    await link.deliver(deviceInfoFrames[1]);
    await link.deliver(
      const JkFrameBuilder().cellInfo(
        counter: 40,
        // 21 mV apart, top to bottom.
        cellVoltages: [for (var i = 0; i < 20; i++) i == 13 ? 3.670 : 3.691],
        cellResistances: List.filled(20, 0.0021),
        packVoltage: 73.8,
        current: -5,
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
    if (riding) await service.startTrip();
    return service;
  }))!;
  addTearDown(service.dispose);
  return service;
}

Future<void> _pumpNow(WidgetTester tester, BmsService service) async {
  tester.view.physicalSize = const Size(390, 2600);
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
        body: NowTab(
          service: service,
          snapshot: service.lastSnapshot,
          settings: AppSettings(),
        ),
      ),
    ),
  );
  await tester.pump();
}

bool _sameRgb(Color a, Color b) =>
    (a.r - b.r).abs() < 0.01 &&
    (a.g - b.g).abs() < 0.01 &&
    (a.b - b.b).abs() < 0.01;

void main() {
  testWidgets('Ahora: power, temperature and voltage before the full pack', (
    tester,
  ) async {
    final service = await _service(tester);
    await _pumpNow(tester, service);
    final power = tester.getTopLeft(find.text('Potencia').first).dy;
    final full = tester
        .getTopLeft(find.textContaining('química de la batería'))
        .dy;
    expect(power, lessThan(full));
  });

  testWidgets('Ahora: the cell delta reads in mV, as on Celdas', (
    tester,
  ) async {
    final service = await _service(tester);
    await _pumpNow(tester, service);
    expect(find.text('0.021'), findsNothing);
    expect(find.text('21'), findsOneWidget);
    expect(find.text('mV'), findsOneWidget);
  });

  testWidgets('Ahora: a ride being recorded gets no decorative volt border', (
    tester,
  ) async {
    final service = await _service(tester, riding: true);
    expect(service.trip.isRecording, isTrue);
    await _pumpNow(tester, service);
    for (final box in tester.widgetList<Container>(find.byType(Container))) {
      final d = box.decoration;
      if (d is! BoxDecoration || d.border is! Border) continue;
      final side = (d.border! as Border).top;
      expect(_sameRgb(side.color, _dark.volt), isFalse);
    }
    await tester.runAsync(() async => service.stopTrip());
  });

  test('the nav press feedback covers the pill, the bar stays a bar', () {
    final shape =
        AppTheme.build().navigationBarTheme.indicatorShape! as TopBarIndicator;
    const rect = Rect.fromLTWH(0, 0, 64, 32);
    final bounds = shape.getOuterPath(rect).getBounds();
    expect(bounds.width, 64);
    expect(bounds.height, 32);
    expect(shape.color, _dark.volt);
  });

  test('the selected tab still draws its volt bar, and only the bar', () {
    final nav = AppTheme.build().navigationBarTheme;
    final shape = nav.indicatorShape! as TopBarIndicator;
    const rect = Rect.fromLTWH(0, 0, 64, 32);
    expect(
      (Canvas canvas) => shape.paint(canvas, rect),
      paints..rrect(color: _dark.volt),
    );
    // The decoration fills the outer path, which is now the whole pill.
    expect(nav.indicatorColor, Colors.transparent);
  });

  test(
    'a stale reading dims the energy bar, but low charge keeps its warning',
    () {
      expect(ChargeSegments.fillFor(_dark, 48, stale: true), _dark.textFaint);
      expect(ChargeSegments.fillFor(_dark, 12, stale: true), _dark.watch);
      expect(ChargeSegments.fillFor(_dark, 48), _dark.volt);
    },
  );

  test('the date picker marks the chosen day in ink, not volt', () {
    final d = AppTheme.build().datePickerTheme;
    const on = {WidgetState.selected};
    expect(d.dayBackgroundColor?.resolve(on), _dark.textPrimary);
    expect(d.dayForegroundColor?.resolve(on), _dark.surface);
    expect(d.todayBorder?.color, _dark.textPrimary);
    expect(d.yearBackgroundColor?.resolve(on), _dark.textPrimary);
  });

  test('no em dash in any app string', () {
    for (final path in ['lib/l10n/app_en.arb', 'lib/l10n/app_es.arb']) {
      final strings = jsonDecode(File(path).readAsStringSync()) as Map;
      for (final MapEntry(:key, :value) in strings.entries) {
        if (value is String) {
          expect(value, isNot(contains('—')), reason: '$path $key');
        }
      }
    }
  });
}
