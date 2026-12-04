import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jk_bms/l10n/app_localizations.dart';
import 'package:jk_bms/src/app_settings.dart';
import 'package:jk_bms/src/ble/simulator/jk_frame_builder.dart';
import 'package:jk_bms/src/bms_service.dart';
import 'package:jk_bms/src/ui/tabs/now_tab.dart';
import 'package:jk_bms/src/ui/theme.dart';

import 'fixtures/captured_frames.dart';
import 'support/fakes.dart';

Uint8List _frame({required double soc, required int counter}) =>
    const JkFrameBuilder().cellInfo(
      counter: counter,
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
    );

void main() {
  testWidgets('an alert on screen takes the place of "Todo en orden"', (
    tester,
  ) async {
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
      service.hapticAlerts = false;
      await link.deliver(deviceInfoFrames[1]);
      await link.deliver(_frame(soc: 48, counter: 40));
      return service;
    }))!;
    addTearDown(service.dispose);

    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Widget host() => MaterialApp(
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
    );
    await tester.pumpWidget(host());
    await tester.pump();
    expect(find.text('Todo en orden'), findsOneWidget);

    await tester.runAsync(() => link.deliver(_frame(soc: 12, counter: 41)));
    await tester.pumpWidget(host());
    await tester.pump();

    expect(find.text('Queda poca carga'), findsOneWidget);
    expect(find.text('Todo en orden'), findsNothing);

    // Leave no one-minute clear timer behind.
    await tester.pumpWidget(const SizedBox());
  });
}
