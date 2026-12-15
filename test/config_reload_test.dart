import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:muzik420/config/app_config.dart';

void main() {
  String? configBackup;

  setUp(() {
    final f = File(AppConfig.cfgPathDisplay);
    configBackup = f.existsSync() ? f.readAsStringSync() : null;
  });

  tearDown(() {
    final f = File(AppConfig.cfgPathDisplay);
    if (configBackup != null) {
      f.parent.createSync(recursive: true);
      f.writeAsStringSync(configBackup!);
    } else if (f.existsSync()) {
      f.deleteSync();
    }
  });

  test('load applies saved theme and notifies root listeners', () async {
    final f = File(AppConfig.cfgPathDisplay);
    f.parent.createSync(recursive: true);
    f.writeAsStringSync(jsonEncode({
      'desktopLayout': true,
      'firstLaunchDone': true,
      'themeName': 'green',
      'colorMode': 'light',
      'wallpaperBg': false,
    }));

    final before = AppConfig.themeRevision.value;
    await AppConfig.load(const <String>[]);

    expect(AppConfig.themeName, 'green');
    expect(AppConfig.isLightMode, isTrue);
    expect(AppConfig.themeRevision.value, greaterThan(before),
        reason: 'корінь має перебудуватися зі збереженою темою');
  });
}
