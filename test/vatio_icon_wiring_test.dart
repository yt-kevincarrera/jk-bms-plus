import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Android draws a notification's small icon from its alpha alone. The full
// launcher icon there is a solid square in the status bar, so every
// notification this app posts has to name the white glyph instead.
String _read(String path) => File(path).readAsStringSync();

void main() {
  test('the notification glyph exists and the manifest names it', () {
    expect(
      File('android/app/src/main/res/drawable/ic_stat_vatio.xml').existsSync(),
      isTrue,
    );
    expect(
      _read('android/app/src/main/AndroidManifest.xml'),
      contains('android:resource="@drawable/ic_stat_vatio"'),
    );
  });

  test('every notification the app posts uses the glyph', () {
    expect(
      _read('lib/src/platform/alert_notifications.dart'),
      isNot(contains('@mipmap/ic_launcher')),
    );
    expect(
      _read('lib/src/platform/alert_notifications.dart'),
      contains("'ic_stat_vatio'"),
    );
    expect(
      _read('lib/src/gps/location_source.dart'),
      contains("name: 'ic_stat_vatio'"),
    );
    expect(
      _read('lib/src/platform/live_notification.dart'),
      contains('NotificationIcon('),
    );
    expect(
      _read(
        'android/app/src/main/kotlin/dev/selector/jk_bms/HandsFreeHostService.kt',
      ),
      contains('R.drawable.ic_stat_vatio'),
    );
  });

  test('the themed icon has its own layer on the mark background', () {
    final pubspec = _read('pubspec.yaml');
    expect(pubspec, contains('adaptive_icon_background: "#141516"'));
    expect(
      pubspec,
      contains('adaptive_icon_monochrome: "assets/icon/icon_monochrome.png"'),
    );
    expect(File('assets/icon/icon_monochrome.png').existsSync(), isTrue);
  });
}
