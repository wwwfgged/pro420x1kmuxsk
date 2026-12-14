// Перевірка живої зміни акцентного кольору з налаштувань.
// 1) Видима секція «Колір теми» — основний шлях користувача.
// 2) Debug-меню (5 тапів по версії) — прихований шлях, лишається робочим.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:muzik420/config/app_config.dart';
import 'package:muzik420/models/song.dart';
import 'package:muzik420/screens/songs_tab_desktop.dart';
import 'package:muzik420/theme/app_theme.dart';

Widget _root() => ValueListenableBuilder<int>(
      valueListenable: AppConfig.themeRevision,
      builder: (_, __, ___) => MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(
          body: SettingsScreen(
            onEasterEgg: () {},
            songs: const <Song>[],
            playlists: const <MusicPlaylist>[],
            onDataChanged: () {},
          ),
        ),
      ),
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

  testWidgets('visible color picker applies accent live', (tester) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_root());
    await tester.pumpAndSettle();

    // Секція «Колір теми» є одразу в параметрах (не тільки в Debug).
    expect(find.text('Колір теми'.toUpperCase()), findsWidgets);

    final red = find.text('Червоний');
    await tester.ensureVisible(red);
    await tester.pumpAndSettle();
    await tester.tap(red);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(AppConfig.themeName, 'red');
    expect(AppTheme.primary, const Color(0xFFF44336));
    // Акцент справді долетів до відрендерених іконок.
    expect(
      find.byWidgetPredicate((w) => w is Icon && w.color == const Color(0xFFF44336)),
      findsWidgets,
    );
  });

  testWidgets('debug menu still applies accent color', (tester) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_root());
    await tester.pumpAndSettle();

    final version = find.textContaining('v6.2.0').first;
    for (var i = 0; i < 5; i++) {
      await tester.tap(version);
      await tester.pump(const Duration(milliseconds: 40));
    }
    await tester.pumpAndSettle();

    expect(find.text('Debug меню'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // «Червоний» є і в параметрах під листом, тому шукаємо саме в листі.
    final redInSheet = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.text('Червоний'),
    );
    await tester.ensureVisible(redInSheet);
    await tester.pumpAndSettle();
    await tester.tap(redInSheet);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(AppConfig.themeName, 'red');
    expect(AppTheme.primary, const Color(0xFFF44336));
  });
}
