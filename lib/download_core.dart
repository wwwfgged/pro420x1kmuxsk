import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import 'models/song.dart';
import 'audio_sniff.dart';
import 'youtube_playlist.dart';

/// Кешуємо обчислену теку один раз за сесію — на Android
/// getExternalStorageDirectory() асинхронний і не варто дьоргати
/// платформний канал на кожен виклик.
Directory? _cachedMusicDir;

Future<Directory> getMusicDir() async {
  if (_cachedMusicDir != null) return _cachedMusicDir!;

  Directory dir;
  if (Platform.isAndroid) {
    // App-specific зовнішнє сховище:
    // /storage/emulated/0/Android/data/<package>/files/pro420x1kmuxsk
    // Не потребує додаткових дозволів на керування всім сховищем.
    final base = await getExternalStorageDirectory();
    if (base == null) {
      // Дуже рідкісний фолбек, якщо зовнішнє сховище недоступне.
      final docs = await getApplicationDocumentsDirectory();
      dir = Directory('${docs.path}/pro420x1kmuxsk');
    } else {
      dir = Directory('${base.path}/pro420x1kmuxsk');
    }
  } else if (Platform.isIOS) {
    // iOS: тільки пісочниця застосунку. Documents видно в застосунку
    // "Файли" (при UIFileSharingEnabled у Info.plist).
    final docs = await getApplicationDocumentsDirectory();
    dir = Directory('${docs.path}/pro420x1kmuxsk');
  } else if (Platform.isWindows) {
    final home = Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'] ?? '.';
    dir = Directory('$home/Music/muzik420');
  } else {
    // Linux/macOS фолбек (для майбутнього).
    final home = Platform.environment['HOME'] ?? '.';
    dir = Directory('$home/Music/muzik420');
  }

  if (!await dir.exists()) await dir.create(recursive: true);
  _cachedMusicDir = dir;
  return dir;
}

typedef ProgressCb = void Function(String status, double progress);

/// Обхід проблем `youtube_explode_dart` 3.1.0 із запитами до YouTube.
///
/// * бібліотека перевіряє доступність стріму HEAD-запитом, а YouTube віддає на
///   нього 403 — підміняємо HEAD на GET із `Range: bytes=0-0`;
/// * медіа-запити бібліотека надсилає методом `get` у нижньому регістрі, а
///   googlevideo відповідає на це 403 — приводимо метод до `GET`;
/// * діапазон байтів бібліотека передає query-параметром `range`, який
///   googlevideo теж відкидає — переносимо його в заголовок `Range`.
class _HeadToGetClient extends http.BaseClient {
  final http.Client _inner;
  _HeadToGetClient([http.Client? inner]) : _inner = inner ?? http.Client();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    var method = request.method.toUpperCase();
    var url = request.url;
    final headers = Map<String, String>.from(request.headers);

    if (method == 'HEAD') {
      method = 'GET';
      headers['range'] = 'bytes=0-0';
    }

    if (url.host.endsWith('googlevideo.com') &&
        url.queryParameters.containsKey('range')) {
      final range = url.queryParameters['range'];
      final query = Map<String, String>.from(url.queryParameters)
        ..remove('range');
      url = url.replace(queryParameters: query);
      if (range != null) headers['range'] = 'bytes=$range';
    }

    if (method == request.method && url == request.url) {
      return _inner.send(request);
    }

    final copy = http.Request(method, url)
      ..headers.addAll(headers)
      ..followRedirects = request.followRedirects
      ..maxRedirects = request.maxRedirects
      ..persistentConnection = request.persistentConnection;
    if (request is http.Request && request.bodyBytes.isNotEmpty) {
      copy.bodyBytes = request.bodyBytes;
    }
    return _inner.send(copy);
  }

  @override
  void close() => _inner.close();
}

/// Створює YoutubeExplode з обходом HEAD-блокування YouTube.
YoutubeExplode createYoutubeExplode() =>
    YoutubeExplode(httpClient: YoutubeHttpClient(_HeadToGetClient()));

/// YouTube з кінця 2026 віддає файл лише першим ~1 МіБ для більшості
/// клієнтів (IOS/ANDROID/ANDROID_VR) без PO-токена: будь-який більший
/// діапазон отримує 403. Клієнт VISIONOS такого обмеження не має, але
/// потребує `visitorData`, інакше YouTube відповідає «Sign in to confirm
/// you’re not a bot». Дані беремо з тієї ж сторінки, що й сама бібліотека.
const _visionOsUserAgent =
    'Mozilla/5.0 (Macintosh; Intel Mac OS X 15_7_3) AppleWebKit/605.1.15 '
    '(KHTML, like Gecko) Version/26.0 Safari/605.1.15';

String? _cachedVisitorData;

Future<String?> _youtubeVisitorData() async {
  final cached = _cachedVisitorData;
  if (cached != null) return cached;
  try {
    final response = await http.get(
      Uri.parse('https://www.youtube.com/sw.js_data'),
      headers: {
        'User-Agent': _visionOsUserAgent,
        'Content-Type': 'application/json',
      },
    ).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) return null;
    var body = response.body;
    if (body.startsWith(")]}'")) body = body.substring(4);
    final data = jsonDecode(body) as List<dynamic>;
    final value = data[0][2][0][0][13] as String?;
    if (value != null && value.isNotEmpty) _cachedVisitorData = value;
    return value;
  } catch (_) {
    return null;
  }
}

Future<YoutubeApiClient?> _visionOsClient() async {
  final visitor = await _youtubeVisitorData();
  if (visitor == null) return null;
  return YoutubeApiClient({
    'context': {
      'client': {
        'clientName': 'VISIONOS',
        'clientVersion': '1.02',
        'deviceMake': 'Apple',
        'deviceModel': 'RealityDevice17,1',
        'userAgent': _visionOsUserAgent,
        'osName': 'visionOS',
        'osVersion': '26.5.23O471',
        'hl': 'en',
        'timeZone': 'UTC',
        'utcOffsetMinutes': 0,
        'visitorData': visitor,
      },
    },
    'contentCheckOk': true,
    'racyCheckOk': true,
  }, 'https://www.youtube.com/youtubei/v1/player?prettyPrint=false',
      headers: {
        'X-Youtube-Client-Name': '101',
        'X-Goog-Visitor-Id': visitor,
      });
}

/// Маніфест стрімів: спершу VISIONOS (єдині повні URL), далі звичайні
/// клієнти як запасні варіанти.
Future<StreamManifest> _getStreamManifest(
    YoutubeExplode yt, String videoId) async {
  final vision = await _visionOsClient();
  final clients = <YoutubeApiClient>[
    if (vision != null) vision,
    YoutubeApiClient.ios,
    YoutubeApiClient.androidSdkless,
  ];
  return yt.videos.streams.getManifest(
    videoId,
    ytClients: clients,
    requireWatchPage: false,
  );
}

/// Варіант стріму для завантаження та розширення файлу під нього.
class _MediaCandidate {
  final StreamInfo info;
  final String ext;
  const _MediaCandidate(this.info, this.ext);
}

/// Впорядкований список стрімів для завантаження.
///
/// Для плейлістів ([preferMuxed] = false) спершу беремо аудіо: AAC/m4a з
/// найвищим бітрейтом, далі будь-яке аудіо (webm/opus), і лише якщо аудіо
/// немає — відео зі звуком. Для звичайного відео-посилання — навпаки.
/// Додаткові варіанти потрібні як запасні: окремі стріми YouTube інколи
/// віддають 403, і тоді краще спробувати інший, ніж втратити весь трек.
List<_MediaCandidate> _mediaCandidates(
  StreamManifest manifest, {
  bool preferMuxed = false,
}) {
  final muxed = [
    for (final s in manifest.muxed.sortByVideoQuality())
      _MediaCandidate(s, 'mp4'),
  ];
  final audio = [
    for (final s in manifest.audioOnly
        .where((s) => s.container == StreamContainer.mp4)
        .sortByBitrate())
      _MediaCandidate(s, 'm4a'),
  ];
  if (audio.isEmpty) {
    audio.addAll([
      for (final s in manifest.audioOnly.sortByBitrate())
        _MediaCandidate(s, 'webm'),
    ]);
  }
  return preferMuxed ? [...muxed, ...audio] : [...audio, ...muxed];
}

/// Завантажує один стрім у файл власними GET-запитами.
///
/// `dart:io`-клієнт `youtube_explode_dart` надсилає метод `get` у нижньому
/// регістрі та `range` query-параметром — googlevideo відповідає 403, після
/// чого бібліотека нескінченно перезапитує маніфест. Тут метод коректний, а
/// діапазон передається заголовком `Range`. Качаємо шматками по 1 МіБ:
/// YouTube тепер вимагає обмежений `Range` і на великі запити віддає 403.
Future<void> _downloadMediaFile(
  _MediaCandidate candidate,
  String filePath, {
  ProgressCb? onProgress,
}) async {
  const chunkSize = 1024 * 1024;
  final total = candidate.info.size.totalBytes;
  final client = http.Client();
  final sink = File(filePath).openWrite();
  var ok = false;
  try {
    var offset = 0;
    while (total <= 0 || offset < total) {
      final from = offset;
      final to = total > 0
          ? (from + chunkSize - 1 < total ? from + chunkSize - 1 : total - 1)
          : from + chunkSize - 1;
      final request = http.Request('GET', candidate.info.url)
        ..headers['Range'] = 'bytes=$from-$to';
      final response =
          await client.send(request).timeout(const Duration(seconds: 60));
      if (response.statusCode >= 400) {
        throw Exception('HTTP ${response.statusCode} для стріму');
      }
      var received = 0;
      await for (final chunk in response.stream) {
        sink.add(chunk);
        received += chunk.length;
        offset += chunk.length;
        final p = total > 0
            ? 0.30 + (offset / total) * 0.65
            : (offset / (10 * 1024 * 1024)).clamp(0.30, 0.95);
        onProgress?.call(
            'Завантажую... ${(offset / 1024 / 1024).toStringAsFixed(1)} MB', p);
      }
      if (received == 0) break;
      if (total <= 0 && response.contentLength != null) break;
    }
    await sink.flush();
    ok = true;
  } finally {
    await sink.close();
    client.close();
    if (!ok) {
      try {
        await File(filePath).delete();
      } catch (_) {}
    }
  }
}

/// Пробує варіанти стрімів по черзі й повертає шлях до готового файлу.
/// `basePath` — шлях без розширення.
Future<String> _downloadMediaCandidates(
  List<_MediaCandidate> candidates,
  String basePath, {
  ProgressCb? onProgress,
}) async {
  Object? lastError;
  for (final candidate in candidates) {
    final path = '$basePath.${candidate.ext}';
    try {
      await _downloadMediaFile(candidate, path, onProgress: onProgress);
      final size = await File(path).length();
      if (size < 10000) throw Exception('порожній файл ($size B)');
      return path;
    } catch (e) {
      lastError = e;
    }
  }
  throw Exception(lastError ?? 'немає доступних стрімів');
}

/// Завантажити відео/аудіо з YouTube за посиланням. Повертає локальний
/// шлях до збереженого файлу, або null при помилці.
/// Використовується і UI-завантажувачем, і відновленням з Google Drive.
Future<String?> downloadYoutubeVideo(String url, {ProgressCb? onProgress}) async {
  final yt = createYoutubeExplode();
  try {
    final base = await getMusicDir();
    onProgress?.call('Підключаюсь...', 0.05);
    final video = await yt.videos.get(url);
    var safe = video.title.replaceAll(RegExp(r'[<>:"/\\|?*#]'), '').trim();
    // Ліміт імені файлу в iOS/Android — 255 БАЙТ, а кирилиця = 2 байти на
    // символ: довга назва з YouTube просто не створювала файл.
    if (safe.length > 80) {
      safe = safe.substring(0, 80);
      final last = safe.codeUnitAt(safe.length - 1);
      if (last >= 0xD800 && last <= 0xDBFF) safe = safe.substring(0, safe.length - 1); // не різати емодзі навпіл
      safe = safe.trim();
    }
    if (safe.isEmpty) safe = 'track_${DateTime.now().millisecondsSinceEpoch}';
    onProgress?.call('Знайдено: ${video.title}', 0.15);

    Directory saveDir = base;
    try {
      final t = await http.get(Uri.parse(video.thumbnails.highResUrl)).timeout(const Duration(seconds: 8));
      if (t.statusCode == 200) {
        final songDir = Directory('${base.path}/$safe');
        if (!await songDir.exists()) await songDir.create(recursive: true);
        await File('${songDir.path}/cover.jpg').writeAsBytes(t.bodyBytes);
        saveDir = songDir;
      }
    } catch (_) {}

    onProgress?.call('Отримую стріми...', 0.25);
    final manifest = await _getStreamManifest(yt, video.id.value);

    final candidates = _mediaCandidates(manifest, preferMuxed: true);
    if (candidates.isEmpty) {
      onProgress?.call('❌ Немає стрімів', 0);
      return null;
    }

    var filePath = await _downloadMediaCandidates(
      candidates,
      '${saveDir.path}/$safe',
      onProgress: onProgress,
    );
    filePath = await fixAudioExtension(filePath);

    try {
      final sourcesFile = File('${base.path}/${SourceStore.fileNameOf()}');
      await SourceStore.set(sourcesFile, filePath, 'https://youtube.com/watch?v=${video.id.value}');
    } catch (_) {}

    onProgress?.call('✅ Завантажено!', 1.0);
    return filePath;
  } catch (e) {
    onProgress?.call('❌ Помилка: $e', 0);
    return null;
  } finally {
    yt.close();
  }
}

/// Завантажити відео/музику з TikTok за посиланням. Повертає локальний
/// шлях до збереженого файлу, або null при помилці.
Future<String?> downloadTikTokVideo(String url, {ProgressCb? onProgress}) async {
  try {
    final base = await getMusicDir();
    onProgress?.call('Підключаюсь до TikTok...', 0.05);
    final r = await http.post(Uri.parse('https://www.tikwm.com/api/'),
      headers: {'Content-Type': 'application/x-www-form-urlencoded', 'User-Agent': 'Mozilla/5.0 (Linux; Android 13)'},
      body: 'url=${Uri.encodeComponent(url)}&count=12&cursor=0&web=1&hd=1',
    ).timeout(const Duration(seconds: 20));
    if (r.statusCode != 200) throw Exception('tikwm статус ${r.statusCode}');
    final d = jsonDecode(r.body);
    if (d['code'] != 0) throw Exception('tikwm: ${d['msg']}');
    final data = d['data'] as Map<String, dynamic>;
    final title = (data['title'] as String? ?? 'TikTok').replaceAll(RegExp(r'[<>:"/\\|?*#]'), '').trim();
    final safe = title.length > 50 ? title.substring(0, 50) : title;
    final dlUrl = data['music_info']?['play'] as String? ?? data['wmplay'] as String? ?? data['play'] as String?;
    final cover = data['cover'] as String?;

    Directory saveDir = base;
    if (cover != null) {
      try {
        final t = await http.get(Uri.parse(cover)).timeout(const Duration(seconds: 8));
        if (t.statusCode == 200) {
          final songDir = Directory('${base.path}/$safe');
          if (!await songDir.exists()) await songDir.create(recursive: true);
          await File('${songDir.path}/cover.jpg').writeAsBytes(t.bodyBytes);
          saveDir = songDir;
        }
      } catch (_) {}
    }
    if (dlUrl == null) throw Exception('Немає посилання');
    onProgress?.call('Знайдено: $title', 0.30);
    final ext = dlUrl.contains('.mp3') ? 'mp3' : 'mp4';
    final req = http.Request('GET', Uri.parse(dlUrl));
    req.headers['User-Agent'] = 'Mozilla/5.0 (Linux; Android 13)';
    req.headers['Referer'] = 'https://www.tiktok.com/';
    final resp = await req.send().timeout(const Duration(minutes: 10));
    final totalB = resp.contentLength ?? 0;
    var recv = 0;
    var filePath = '${saveDir.path}/$safe.$ext';
    final sink = File(filePath).openWrite();
    await for (final chunk in resp.stream) {
      sink.add(chunk); recv += chunk.length;
      final p = totalB > 0 ? 0.30 + (recv / totalB) * 0.70 : (recv / (20*1024*1024)).clamp(0.30, 0.95);
      onProgress?.call('Завантажую... ${(recv/1024/1024).toStringAsFixed(1)} MB', p);
    }
    await sink.flush(); await sink.close();
    final size = await File(filePath).length();
    if (size < 5000) throw Exception('Файл порожній');
    // TikTok-звук приходить як голий mp3/aac — виправляємо розширення за вмістом.
    filePath = await fixAudioExtension(filePath);

    try {
      final sourcesFile = File('${base.path}/${SourceStore.fileNameOf()}');
      await SourceStore.set(sourcesFile, filePath, url);
    } catch (_) {}

    onProgress?.call('✅ Завантажено!', 1.0);
    return filePath;
  } catch (e) {
    onProgress?.call('❌ Помилка: $e', 0);
    return null;
  }
}

/// Прибирає символи, заборонені у назвах файлів Windows/Android/iOS,
/// стискає пробіли й обрізає задовгу назву (ліміт імені — 255 байт).
/// Використовується і для теки плейліста, і для окремих треків.
String sanitizeMediaName(String raw, {int maxLength = 80}) {
  var name = raw
      .replaceAll(RegExp(r'[<>:"/\\|?*#]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim()
      .replaceAll(RegExp(r'[. ]+$'), '');
  if (name.length > maxLength) {
    name = name.substring(0, maxLength);
    final last = name.codeUnitAt(name.length - 1);
    // Не різати емодзі навпіл.
    if (last >= 0xD800 && last <= 0xDBFF) {
      name = name.substring(0, name.length - 1);
    }
    name = name.replaceAll(RegExp(r'[. ]+$'), '').trim();
  }
  if (name.isEmpty) name = 'track_${DateTime.now().millisecondsSinceEpoch}';
  return name;
}

/// Знаходить вільну базову назву в теці: «Пісня», «Пісня (2)», «Пісня (3)»...
/// Потрібно, бо плейлісти бувають із однаковими назвами треків.
Future<String> _uniqueBaseName(Directory dir, String base) async {
  final used = <String>{};
  if (await dir.exists()) {
    for (final f in dir.listSync()) {
      if (f is File &&
          RegExp(r'\.(mp3|m4a|aac|mp4|webm|ogg)$', caseSensitive: false)
              .hasMatch(f.path)) {
        used.add(stripAudioExt(basenameOf(f.path)).toLowerCase());
      }
    }
  }
  if (!used.contains(base.toLowerCase())) return base;
  var i = 2;
  while (used.contains('${base.toLowerCase()} ($i)')) {
    i++;
  }
  return '$base ($i)';
}

/// Шукає вже завантажений аудіофайл із такою базовою назвою.
/// Потрібно, щоб повторне завантаження плейлиста не плодило копії «(2)».
File? _existingAudioFile(Directory dir, String baseName) {
  for (final ext in const ['m4a', 'mp3', 'aac', 'mp4', 'webm', 'ogg']) {
    final file = File('${dir.path}/$baseName.$ext');
    try {
      if (file.existsSync() && file.lengthSync() > 0) return file;
    } catch (_) {}
  }
  return null;
}

/// Завантажує один трек імпортованого плейліста у спільну теку.
///
/// YouTube-треки качаються напряму за `videoId`. Для Spotify `videoId`
/// порожній, тому трек спершу шукається на YouTube за назвою та виконавцем.
/// Повертає локальний шлях до файлу або `null`, якщо трек не вдався.
Future<String?> downloadPlaylistTrack(
  ImportedTrack track, {
  required Directory targetDir,
  YoutubeExplode? youtube,
  ProgressCb? onProgress,
}) async {
  final ownsClient = youtube == null;
  final yt = youtube ?? createYoutubeExplode();
  try {
    onProgress?.call('Підключаюсь...', 0.05);
    var videoId = track.videoId;
    if (videoId == null) {
      onProgress?.call('Шукаю на YouTube: ${track.title}', 0.08);
      final results = await yt.search.search(track.query);
      if (results.isEmpty) {
        onProgress?.call('❌ Не знайдено на YouTube: ${track.title}', 0);
        return null;
      }
      // Беремо перший результат у межах типової тривалості пісні, щоб не
      // вхопити багатогодинний мікс/повний альбом замість самого треку.
      var best = results.first;
      for (final r in results) {
        final d = r.duration;
        if (d != null &&
            d >= const Duration(seconds: 20) &&
            d <= const Duration(minutes: 15)) {
          best = r;
          break;
        }
      }
      videoId = best.id.value;
    }

    if (!await targetDir.exists()) await targetDir.create(recursive: true);
    final cleanBase = sanitizeMediaName(track.title);
    final watchUrl = 'https://youtube.com/watch?v=$videoId';

    // Повторне завантаження того ж плейлиста не має створювати копії
    // «(2)»: якщо трек уже лежить у теці, повертаємо наявний файл.
    final existing = _existingAudioFile(targetDir, cleanBase);
    if (existing != null) {
      try {
        final musicDir = await getMusicDir();
        final sourcesFile =
            File('${musicDir.path}/${SourceStore.fileNameOf()}');
        await SourceStore.set(sourcesFile, existing.path, watchUrl);
      } catch (_) {}
      onProgress?.call('✅ ${track.title} (уже завантажено)', 1.0);
      return existing.path;
    }

    final base = await _uniqueBaseName(targetDir, cleanBase);

    // Обкладинка треку: окремий jpg із тим самим ім'ям, що й аудіо.
    try {
      final t = await http
          .get(Uri.parse('https://i.ytimg.com/vi/$videoId/hqdefault.jpg'))
          .timeout(const Duration(seconds: 8));
      if (t.statusCode == 200) {
        await File('${targetDir.path}/$base.jpg').writeAsBytes(t.bodyBytes);
      }
    } catch (_) {}

    onProgress?.call('Отримую стріми...', 0.25);
    final manifest = await _getStreamManifest(yt, videoId);

    // Для плейлістів качаємо саме аудіо: воно в рази менше за відео,
    // а плеєр усе одно відтворює лише звук.
    final candidates = _mediaCandidates(manifest);
    if (candidates.isEmpty) {
      onProgress?.call('❌ Немає стрімів: ${track.title}', 0);
      return null;
    }

    final filePath = await fixAudioExtension(
      await _downloadMediaCandidates(
        candidates,
        '${targetDir.path}/$base',
        onProgress: onProgress,
      ),
    );

    try {
      final musicDir = await getMusicDir();
      final sourcesFile = File('${musicDir.path}/${SourceStore.fileNameOf()}');
      await SourceStore.set(sourcesFile, filePath, watchUrl);
    } catch (_) {}

    onProgress?.call('✅ ${track.title}', 1.0);
    return filePath;
  } catch (e) {
    onProgress?.call('❌ ${track.title}: $e', 0);
    return null;
  } finally {
    if (ownsClient) yt.close();
  }
}

/// Реєструє завантажений імпортований плейлист у `playlists.txt`, щоб він
/// з'явився в розділі «Плейлисти», а не лишився лише текою з файлами.
/// Якщо плейлист із такою назвою вже є — треки додаються до нього без
/// дублікатів.
Future<void> saveDownloadedPlaylist(
    String name, List<String> songPaths) async {
  if (songPaths.isEmpty) return;
  final base = await getMusicDir();
  final file = File('${base.path}/${PlaylistStore.fileName()}');
  await PlaylistStore.addSongs(file, name, songPaths);
}

/// Завантажити за посиланням, автоматично визначивши YouTube чи TikTok.
Future<String?> downloadFromUrl(String url, {ProgressCb? onProgress}) async {
  final lower = url.toLowerCase();
  if (lower.contains('tiktok.com')) {
    return downloadTikTokVideo(url, onProgress: onProgress);
  }
  return downloadYoutubeVideo(url, onProgress: onProgress);
}
