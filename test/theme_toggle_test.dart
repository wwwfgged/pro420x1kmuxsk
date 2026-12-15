// Перемикання світлої/темної теми в Налаштуваннях має одразу
// перебудовувати весь ПК-інтерфейс (корінь слухає themeRevision).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:muzik420/config/app_config.dart';
import 'package:muzik420/models/song.dart';
import 'package:muzik420/screens/songs_tab_desktop.dart';
import 'package:muzik420/theme/app_palette.dart';
import 'package:muzik420/theme/app_theme.dart';

Widget _root() => ValueListenableBuilder<int>(
      valueListenable: AppConfig.themeRevision,
      builder: (_, __, ___) {
        final light = AppConfig.isLightMode;
        return MaterialApp(
          theme: (light ? ThemeData.light() : ThemeData.dark()).copyWith(
            scaffoldBackgroundColor: AppPalette.scaffold,
          ),
          home: Scaffold(
            body: SettingsScreen(
              onEasterEgg: () {},
              songs: const <Song>[],
              playlists: const <MusicPlaylist>[],
              onDataChanged: () {},
            ),
          ),
        );
      },
    );

String get _cfgPath {
  final appData = Platform.environment['APPDATA'];
  return appData == null || appData.isEmpty
      ? '${Platform.environment['USERPROFILE']}/AppData/Roaming/muzik420/config.json'
      : '$appData/muzik420/config.json';
}

void main() {
  String? configBackup;

  setUp(() {
    // AppConfig._save() пише в реальний config.json — зберігаємо його
    // вміст і повертаємо після тесту, щоб не змінювати налаштування машини.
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

  testWidgets('light theme toggle rebuilds palette live', (tester) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_root());
    await tester.pumpAndSettle();

    // Стартуємо з темної, щоб тест був детермінований.
    if (AppConfig.isLightMode) {
      await AppConfig.setColorMode('dark');
      await tester.pumpAndSettle();
    }
    final darkScaffold = AppPalette.scaffold;
    expect(darkScaffold, const Color(0xFF12121A));

    await tester.ensureVisible(find.text('Світла тема'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Світла тема'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(AppConfig.isLightMode, isTrue);
    expect(AppPalette.scaffold, const Color(0xFFD8DBE3));
    expect(AppPalette.accent, AppTheme.primary);

    // Корінь справді перебудувався на світлу тему (MaterialApp + палітра).
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.theme!.brightness, Brightness.light);
    final ctx = tester.element(find.byType(SettingsScreen));
    expect(Theme.of(ctx).brightness, Brightness.light);

    // І назад — темна тема теж повертається одразу.
    await tester.ensureVisible(find.text('Світла тема'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Світла тема'));
    await tester.pumpAndSettle();
    expect(AppConfig.isLightMode, isFalse);
    expect(AppPalette.scaffold, darkScaffold);
  });
}
