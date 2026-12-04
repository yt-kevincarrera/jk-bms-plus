import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jk_bms/l10n/app_localizations.dart';
import 'package:jk_bms/src/app_settings.dart';
import 'package:jk_bms/src/ble/simulator/jk_frame_builder.dart';
import 'package:jk_bms/src/bms_service.dart';
import 'package:jk_bms/src/metrics/range_estimator.dart';
import 'package:jk_bms/src/ui/theme.dart';
import 'package:jk_bms/src/ui/trip_screen.dart';
import 'package:jk_bms/src/ui/widgets/cockpit.dart';

import 'fixtures/captured_frames.dart';
import 'support/fakes.dart';

Future<BmsService> _service(
  WidgetTester tester, {
  required bool learned,
  double soc = 48,
}) async {
  final link = FakeLink();
  final service = (await tester.runAsync(() async {
    final service = BmsService(
      transport: link,
      locationFactory: StubLocation.new,
    );
    await service.connect('AA:BB', name: 'JK');
    service.applySettings(haptics: false, rawFrames: false, autoTrip: false);
    if (learned) {
      service.rangeEstimator = RangeEstimator(
        learnedWhPerKm: 31,
        learnedKm: 244,
      );
    }
    await link.deliver(deviceInfoFrames[1]);
    await link.deliver(
      const JkFrameBuilder().cellInfo(
        counter: 50,
        cellVoltages: List.filled(20, 3.689),
        cellResistances: List.filled(20, 0.0021),
        packVoltage: 73.8,
        current: -5,
        temperatures: const [30.0, 29.0],
        mosfetTemp: 31,
        soc: soc,
        soh: 97,
        remainingCapacityAh: 45 * soc / 100,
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

Future<void> _pump(
  WidgetTester tester,
  BmsService service, {
  double scale = 1,
  Size size = const Size(390, 1600),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMessageHandler(
        'dev.flutter.pigeon.wakelock_plus_platform_interface.WakelockPlusApi.toggle',
        (_) async => const StandardMessageCodec().encodeMessage(<Object?>[]),
      );
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.build(),
      locale: const Locale('es'),
      localizationsDelegates: AppL10n.localizationsDelegates,
      supportedLocales: AppL10n.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: TripScreen(service: service, settings: AppSettings()),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('speed and range left share the top line', (tester) async {
    final service = await _service(tester, learned: true);
    await _pump(tester, service);
    final speed = tester.getTopLeft(find.text('Velocidad'));
    final range = tester.getTopLeft(find.text('Te quedan'));
    expect(speed.dy, range.dy);
    expect(range.dx, greaterThan(speed.dx));
    final headline = tester.widget<RideHeadline>(find.byType(RideHeadline));
    expect(headline.range, '47');
    expect(headline.rangeNote, 'entre 42 y 51 km');
    expect(tester.takeException(), isNull);
  });

  testWidgets('at 200 % text the two readings stack instead of clipping', (
    tester,
  ) async {
    final service = await _service(tester, learned: true);
    await _pump(tester, service, scale: 2, size: const Size(320, 2400));
    final speed = tester.getTopLeft(find.text('Velocidad'));
    final range = tester.getTopLeft(find.text('Te quedan'));
    expect(range.dy, greaterThan(speed.dy));
    expect(tester.takeException(), isNull);
  });

  testWidgets('with nothing learned, range left is unknown, not zero', (
    tester,
  ) async {
    final service = await _service(tester, learned: false);
    await _pump(tester, service);
    expect(find.text('Te quedan'), findsOneWidget);
    final headline = tester.widget<RideHeadline>(find.byType(RideHeadline));
    expect(headline.range, '--');
    expect(headline.rangeAvailable, isFalse);
    expect(headline.rangeNote, 'Registra viajes para estimar la autonomía.');
  });

  testWidgets('learned but empty: no band of 0 to 0 km', (tester) async {
    final service = await _service(tester, learned: true, soc: 0);
    await _pump(tester, service);
    final headline = tester.widget<RideHeadline>(find.byType(RideHeadline));
    expect(headline.range, '--');
    expect(find.textContaining('entre 0 y 0'), findsNothing);
  });
}
