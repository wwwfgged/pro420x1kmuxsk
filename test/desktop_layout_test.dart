// Регресійні перевірки ПК-лейауту: на вузькому вікні 800x600 новий
// модульний UI не повинен давати RenderFlex overflow і не має губити
// ключові підписи. Запуск: flutter test test/desktop_layout_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:muzik420/models/song.dart';
import 'package:muzik420/screens/songs_tab_desktop.dart';

Widget _host(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(body: child),
    );

List<Song> _songs(int n) => List.generate(
      n,
      (i) => Song(
        title: i == 2
            ? 'Дуже довга назва треку, яка мусить обрізатися трьома крапками'
            : 'Пісня $i',
        artist: 'Виконавець із довгим ім’ям $i',
        filePath: 'C:/fake/track_$i.mp3',
      ),
    );

void main() {
  testWidgets('desktop songs list 800x600 no overflow', (tester) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_host(SongsTabDesktop(
      songs: _songs(14),
      playlists: const <MusicPlaylist>[],
      onPlay: (_) {},
      onPlayPlaylist: (_, __) {},
      onRefresh: () {},
      editMode: false,
      onToggleEdit: () {},
      onSongMenu: (_, {bool inPlaylist = false}) {},
      onCreatePlaylist: () {},
      onDeletePlaylist: (_) {},
      onVersionTap: () {},
      onSettings: () {},
    )));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    // «Всі пісні» є і в сайдбарі, і в заголовку — обидва місця живі.
    expect(find.text('Всі пісні'), findsNWidgets(2));
    expect(find.text('#  НАЗВА'), findsOneWidget);
    expect(find.text('ВИКОНАВЕЦЬ'), findsOneWidget);
  });

  testWidgets('empty songs state 800x600 no overflow', (tester) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_host(SongsTabDesktop(
      songs: const <Song>[],
      playlists: const <MusicPlaylist>[],
      onPlay: (_) {},
      onPlayPlaylist: (_, __) {},
      onRefresh: () {},
      editMode: false,
      onToggleEdit: () {},
      onSongMenu: (_, {bool inPlaylist = false}) {},
      onCreatePlaylist: () {},
      onDeletePlaylist: (_) {},
      onVersionTap: () {},
      onSettings: () {},
    )));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Немає пісень'), findsOneWidget);
  });

  testWidgets('settings screen 800x600 no overflow', (tester) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_host(SettingsScreen(
      onEasterEgg: () {},
      songs: _songs(3),
      playlists: const <MusicPlaylist>[],
      onDataChanged: () {},
    )));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Налаштування'), findsOneWidget);
    expect(find.text('Світла тема'), findsOneWidget);
    expect(find.text('Розмір шрифту'), findsOneWidget);
  });
}
