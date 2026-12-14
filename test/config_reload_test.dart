// Регресія: AppConfig.load() читає config.json ПІСЛЯ першого кадру.
// Раніше збережена тема застосовувалась до екранів, але корінь
// (MaterialApp/діалоги/індикатори) лишався зі стартовим акцентом —
// після перезапуску здавалося, що зміна кольору не збереглася.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:muzik420/config/app_config.dart';

String get _cfgPath {
  final appData = Platform.environment['APPDATA'];
  return appData == null || appData.isEmpty
      ? '${Platform.environment['USERPROFILE']}/AppData/Roaming/muzik420/config.json'
      : '$appData/muzik420/config.json';
}

void main() {
  String? configBackup;

  setUp(() {
    final f = File(_cfgPath);
    configBackup = f.existsSync() ? f.readAsStringSync() : null;
  });

  tearDown(() {
    final f = File(_cfgPath);
    if (configBackup != null) {
      f.parent.createSync(recursive: true);
      f.writeAsStringSync(configBackup!);
    } else if (f.existsSync()) {
      f.deleteSync();
    }
  });

  test('load applies saved theme and notifies root listeners', () async {
    final f = File(_cfgPath);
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
