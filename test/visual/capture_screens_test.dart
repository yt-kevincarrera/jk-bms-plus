// Renders the main screens to PNG for design review. Skipped in the normal
// suite; run with:
//
//   flutter test test/visual/capture_screens_test.dart --dart-define=CAPTURE=true
//
// The images land in build/vatio-capture/. They come from Flutter's widget
// test renderer with the real fonts loaded, not from a phone.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jk_bms/l10n/app_localizations.dart';
import 'package:jk_bms/src/app_settings.dart';
import 'package:jk_bms/src/ble/simulator/jk_frame_builder.dart';
import 'package:jk_bms/src/bms_service.dart';
import 'package:jk_bms/src/gps/location_source.dart';
import 'package:jk_bms/src/metrics/range_estimator.dart';
import 'package:jk_bms/src/ui/tabs/battery_tab.dart';
import 'package:jk_bms/src/ui/tabs/now_tab.dart';
import 'package:jk_bms/src/ui/theme.dart';
import 'package:jk_bms/src/ui/trip_screen.dart';

import '../fixtures/captured_frames.dart';
import '../support/fakes.dart';

const _capture = bool.fromEnvironment('CAPTURE');
const _out = 'build/vatio-capture';

Future<void> _loadFonts() async {
  Future<void> family(String name, List<String> files) async {
    final loader = FontLoader(name);
    for (final f in files) {
      final bytes = File(f).readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }

  await family('Barlow', [
    'assets/fonts/Barlow-Regular.ttf',
    'assets/fonts/Barlow-Medium.ttf',
    'assets/fonts/Barlow-SemiBold.ttf',
  ]);
  await family('BarlowCondensed', ['assets/fonts/BarlowCondensed-SemiBold.ttf']);
  final root = Platform.environment['FLUTTER_ROOT'] ??
      'C:/Users/carre/develop/flutter';
  await family('MaterialIcons', [
    '$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
  ]);
}

/// 20 cells around 3.689 V; [weakCell] (1-based) sits 19 mV low.
List<double> _cells({int? weakCell}) => [
  for (var i = 1; i <= 20; i++)
    i == weakCell ? 3.670 : 3.688 + (i * 7 % 4) * 0.001,
];

Future<BmsService> _service(
  WidgetTester tester, {
  int? weakCell,
  double current = 5.1,
}) async {
  final link = FakeLink();
  final service = (await tester.runAsync(
    () async => BmsService(transport: link, locationFactory: StubLocation.new),
  ))!;
  await tester.runAsync(() async {
    await service.connect('AA:BB', name: 'ANT 20S');
    service.applySettings(haptics: false, rawFrames: false, autoTrip: false);
    service.rangeEstimator = RangeEstimator(
      learnedWhPerKm: 31,
      learnedKm: 244.2,
    );
    await link.deliver(deviceInfoFrames[1]);
    const builder = JkFrameBuilder();
    for (var i = 0; i < 8; i++) {
      await link.deliver(
        builder.cellInfo(
          counter: 30 + i,
          cellVoltages: _cells(weakCell: weakCell),
          cellResistances: List.filled(20, 0.0021),
          packVoltage: 73.8,
          current: current,
          temperatures: const [30.2, 29.4],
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
          totalRuntimeSeconds: 14400 + i,
        ),
      );
    }
  });
  return service;
}

Future<void> _shoot(
  WidgetTester tester,
  String name,
  Widget Function() screen, {
  Brightness brightness = Brightness.dark,
  double textScale = 1,
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final key = GlobalKey();
  await tester.pumpWidget(
    RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(brightness: brightness),
        locale: const Locale('es'),
        localizationsDelegates: AppL10n.localizationsDelegates,
        supportedLocales: AppL10n.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: Scaffold(body: SafeArea(child: screen())),
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    Directory(_out).createSync(recursive: true);
    File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
  expect(tester.takeException(), isNull, reason: name);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    if (!_capture) return;
    await _loadFonts();
    // The riding screen asks to keep the display awake; there is no plugin
    // behind the channel in a widget test.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(
          'dev.flutter.pigeon.wakelock_plus_platform_interface.WakelockPlusApi.toggle',
          (_) async => const StandardMessageCodec().encodeMessage(<Object?>[]),
        );
  });

  for (final b in Brightness.values) {
    final mode = b == Brightness.dark ? 'dark' : 'light';
    testWidgets('now $mode', skip: !_capture, (tester) async {
      final service = await _service(tester);
      final settings = AppSettings();
      await _shoot(
        tester,
        'now-$mode',
        () => NowTab(
          service: service,
          snapshot: service.lastSnapshot,
          settings: settings,
        ),
        brightness: b,
      );
    });

    testWidgets('cells $mode', skip: !_capture, (tester) async {
      final service = await _service(tester, weakCell: 14);
      await _shoot(
        tester,
        'cells-$mode',
        () => BatteryTab(service: service, snapshot: service.lastSnapshot),
        brightness: b,
      );
    });

    testWidgets('ride $mode', skip: !_capture, (tester) async {
      final service = await _service(tester, current: -5.1);
      final settings = AppSettings();
      await _shoot(
        tester,
        'ride-$mode',
        () => TripScreen(service: service, settings: settings),
        brightness: b,
      );
    });
  }

  testWidgets('now large text', skip: !_capture, (tester) async {
    final service = await _service(tester);
    final settings = AppSettings();
    await _shoot(
      tester,
      'now-large-text',
      () => NowTab(
        service: service,
        snapshot: service.lastSnapshot,
        settings: settings,
      ),
      textScale: 2,
      size: const Size(320, 1000),
    );
  });

  // Keeps the GeoFix import honest for the ride capture once it records.
  test('fixture types', skip: !_capture, () {
    expect(GeoFix, isNotNull);
  });
}
