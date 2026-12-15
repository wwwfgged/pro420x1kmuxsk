import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:muzik420/models/song.dart';

// Плейлисти після імпорту YouTube/Spotify: шляхи завантажених треків
// додаються в playlists.txt, наявні плейлисти не губляться, дублікати
// шляхів не накопичуються при повторному завантаженні.
void main() {
  late Directory tempDir;
  late File file;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('muzik420_pl_');
    file = File('${tempDir.path}/${PlaylistStore.fileName()}');
  });

  tearDown(() async {
    try {
      await tempDir.delete(recursive: true);
    } catch (_) {}
  });

  test('addSongs creates a playlist and deduplicates paths', () async {
    await PlaylistStore.addSongs(file, 'Мій імпорт', [
      r'C:\Music\a.mp3',
      r'C:\Music\b.mp3',
      r'C:\Music\a.mp3',
    ]);
    await PlaylistStore.addSongs(file, 'Мій імпорт', [
      r'C:\Music\b.mp3',
      r'C:\Music\c.mp3',
    ]);

    final entries = await PlaylistStore.readAll(file);
    expect(entries.length, 1);
    expect(entries.single.name, 'Мій імпорт');
    expect(entries.single.paths, [
      r'C:\Music\a.mp3',
      r'C:\Music\b.mp3',
      r'C:\Music\c.mp3',
    ]);
  });

  test('addSongs keeps existing playlists untouched', () async {
    await PlaylistStore.createPlaylist(file, 'Старий плейлист');
    await PlaylistStore.addSongs(file, 'Старий плейлист', [r'C:\old.mp3']);
    await PlaylistStore.addSongs(file, 'Новий імпорт', [r'C:\new.m4a']);

    final entries = await PlaylistStore.readAll(file);
    expect(entries.map((e) => e.name), ['Старий плейлист', 'Новий імпорт']);
    expect(entries.first.paths, [r'C:\old.mp3']);
    expect(entries.last.paths, [r'C:\new.m4a']);
  });

  test('empty paths do not create an empty playlist', () async {
    await PlaylistStore.addSongs(file, 'Порожній', const []);
    final entries = await PlaylistStore.readAll(file);
    expect(entries, isEmpty);
  });
}
