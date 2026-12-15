import 'dart:convert';

import 'package:http/http.dart' as http;

/// РћРґРёРЅ С‚СЂРµРє Сѓ РїР»РµР№Р»С–СЃС‚С–, СЏРєРёР№ С‚СЂРµР±Р° С–РјРїРѕСЂС‚СѓРІР°С‚Рё.
///
/// Р”Р»СЏ YouTube `videoId` Р·Р°РїРѕРІРЅРµРЅРёР№ вЂ” РєР°С‡Р°С”РјРѕ РЅР°РїСЂСЏРјСѓ.
/// Р”Р»СЏ Spotify `videoId == null`, Р° `query` РІРёРєРѕСЂРёСЃС‚РѕРІСѓС”С‚СЊСЃСЏ РґР»СЏ РїРѕС€СѓРєСѓ
/// РІС–РґРїРѕРІС–РґРЅРѕРіРѕ РІС–РґРµРѕ РЅР° YouTube.
class ImportedTrack {
  final String? videoId;
  final String query;
  final String title;
  final String? author;

  const ImportedTrack({
    this.videoId,
    required this.query,
    required this.title,
    this.author,
  });
}

/// Р РѕР·РїР°СЂСЃРµРЅРёР№ РїР»РµР№Р»С–СЃС‚ С–Р· YouTube Р°Р±Рѕ Spotify (Р±РµР· Р·Р°РІР°РЅС‚Р°Р¶РµРЅРЅСЏ).
class ImportedPlaylist {
  final String title;
  final String source; // 'YouTube' | 'Spotify'
  final List<ImportedTrack> entries;
  final String? coverUrl;

  const ImportedPlaylist({
    required this.title,
    required this.source,
    required this.entries,
    this.coverUrl,
  });

  int get length => entries.length;
}

const _browserUserAgent =
    'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
    '(KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36';

const _pageHeaders = {
  'User-Agent': _browserUserAgent,
  'Accept-Language': 'en-US,en;q=0.9',
};

// ---------------------------------------------------------------------------
// Р РѕР·РїС–Р·РЅР°РІР°РЅРЅСЏ РїРѕСЃРёР»Р°РЅСЊ
// ---------------------------------------------------------------------------

/// Р’РёС‚СЏРіСѓС” ID РїР»РµР№Р»С–СЃС‚Р° YouTube Р· РїРѕСЃРёР»Р°РЅРЅСЏ.
///
/// РџС–РґС‚СЂРёРјСѓС”:
///  - https://youtube.com/playlist?list=PL...
///  - https://music.youtube.com/playlist?list=PL...
///  - https://www.youtube.com/playlist?list=PL...&si=...
///  - СЃРёСЂРёР№ ID `PL...` / `UU...` / `OLAK5uy_...`
///
/// РџРѕСЃРёР»Р°РЅРЅСЏ РЅР° РєРѕРЅРєСЂРµС‚РЅРµ РІС–РґРµРѕ (`watch?v=...&list=...`, `youtu.be/ID?list=...`)
/// РїР»РµР№Р»С–СЃС‚РѕРј РќР• РІРІР°Р¶Р°С”С‚СЊСЃСЏ вЂ” С–РЅР°РєС€Рµ РєРѕСЂРёСЃС‚СѓРІР°С‡, СЏРєРёР№ РІСЃС‚Р°РІРёРІ РІС–РґРµРѕ Р· РїР»РµР№Р»С–СЃС‚Р°,
/// РЅРµСЃРїРѕРґС–РІР°РЅРѕ РєР°С‡Р°РІ Р±Рё РІРµСЃСЊ РїР»РµР№Р»С–СЃС‚.
String? youtubePlaylistIdFromUrl(String url) {
  final text = url.trim();
  if (text.isEmpty) return null;

  // РЎРёСЂРёР№ ID РїР»РµР№Р»С–СЃС‚Р°.
  if (RegExp(r'^(PL|UU|LL|FL|OLAK5uy_)[A-Za-z0-9_-]{10,}$').hasMatch(text)) {
    return text;
  }

  final uri = Uri.tryParse(text);
  if (uri == null) return null;
  final host = uri.host.toLowerCase();
  if (!host.contains('youtube.com') && !host.contains('youtu.be')) return null;

  final list = uri.queryParameters['list'];
  if (list == null || list.isEmpty) return null;

  final path = uri.path.toLowerCase();
  final isPlaylistPath = path.contains('/playlist') || path.contains('/browse');
  // watch?v=..., youtu.be/<id>?list=... вЂ” С†Рµ РІС–РґРµРѕ, РЅРµ РїР»РµР№Р»С–СЃС‚.
  if (!isPlaylistPath) return null;

  return list;
}

bool isYoutubePlaylistUrl(String url) => youtubePlaylistIdFromUrl(url) != null;

class SpotifyLink {
  final String kind; // playlist | album | track
  final String id;
  const SpotifyLink(this.kind, this.id);
}

/// Р’РёС‚СЏРіСѓС” playlist/album/track ID Р· РїРѕСЃРёР»Р°РЅРЅСЏ Spotify.
SpotifyLink? spotifyLinkFromUrl(String url) {
  final text = url.trim();
  if (text.isEmpty) return null;

  final uriLike = RegExp(r'^spotify:(playlist|album|track):([A-Za-z0-9]+)$')
      .firstMatch(text);
  if (uriLike != null) {
    return SpotifyLink(uriLike.group(1)!, uriLike.group(2)!);
  }

  final uri = Uri.tryParse(text);
  if (uri == null) return null;
  if (uri.host.toLowerCase() != 'open.spotify.com') return null;
  if (uri.pathSegments.length < 2) return null;
  final kind = uri.pathSegments[0];
  final id = uri.pathSegments[1];
  if (kind != 'playlist' && kind != 'album' && kind != 'track') return null;
  if (!RegExp(r'^[A-Za-z0-9]+$').hasMatch(id)) return null;
  return SpotifyLink(kind, id);
}

/// Р§Рё С†Рµ РїРѕСЃРёР»Р°РЅРЅСЏ РЅР° РїР»РµР№Р»С–СЃС‚/Р°Р»СЊР±РѕРј Spotify (С‚СЂРµРє РїРѕРєРё РЅРµ С–РјРїРѕСЂС‚СѓС”РјРѕ).
bool isSpotifyPlaylistUrl(String url) {
  final link = spotifyLinkFromUrl(url);
  return link != null && (link.kind == 'playlist' || link.kind == 'album');
}

/// Р—Р°РІР°РЅС‚Р°Р¶СѓС” РјРµС‚Р°РґР°РЅС– РїР»РµР№Р»С–СЃС‚Р° Р·Р° РїРѕСЃРёР»Р°РЅРЅСЏРј YouTube Р°Р±Рѕ Spotify.
Future<ImportedPlaylist> fetchPlaylistByUrl(String url) async {
  if (isSpotifyPlaylistUrl(url)) return fetchSpotifyPlaylist(url);
  if (isYoutubePlaylistUrl(url)) return fetchYoutubePlaylist(url);
  throw const FormatException(
      'РџС–РґС‚СЂРёРјСѓСЋС‚СЊСЃСЏ РїР»РµР№Р»С–СЃС‚Рё YouTube С‚Р° Spotify (РїРѕСЃРёР»Р°РЅРЅСЏ Р°Р±Рѕ ID).');
}

// ---------------------------------------------------------------------------
// YouTube
// ---------------------------------------------------------------------------

class _Collector {
  final List<ImportedTrack> videos = [];
  final Set<String> _seenVideos = {};
  final List<String> tokens = [];
  final Set<String> _seenTokens = {};

  void addVideo(String id, String title, {String? author}) {
    if (id.length != 11) return;
    if (!_seenVideos.add(id)) return;
    final cleanTitle = title.trim();
    videos.add(ImportedTrack(
      videoId: id,
      query: cleanTitle.isEmpty ? id : cleanTitle,
      title: cleanTitle.isEmpty ? id : cleanTitle,
      author: author,
    ));
  }

  void addToken(String token) {
    if (token.isEmpty) return;
    if (_seenTokens.add(token)) tokens.add(token);
  }
}

bool _isVideoItem(Object? item) {
  if (item is! Map) return false;
  final lockup = item['lockupViewModel'];
  if (lockup is Map &&
      lockup['contentType'] == 'LOCKUP_CONTENT_TYPE_VIDEO') {
    final id = lockup['contentId']?.toString() ?? '';
    if (id.length == 11) return true;
  }
  final pv = item['playlistVideoRenderer'];
  if (pv is Map && pv['videoId'] is String) return true;
  return false;
}

/// Р—РЅР°С…РѕРґРёС‚СЊ СЃР°РјРµ СЃРµРєС†С–СЋ Р· РІС–РґРµРѕ РїР»РµР№Р»С–СЃС‚Р°, С‰РѕР± РЅРµ Р·Р°С‡РµРїРёС‚Рё Р±Р»РѕРє
/// В«СЂРµРєРѕРјРµРЅРґРѕРІР°РЅС– РїР»РµР№Р»С–СЃС‚РёВ» С‚Р° Р№РѕРіРѕ continuation-С‚РѕРєРµРЅ.
Map? _findVideoItemSection(Object? node) {
  Map? found;
  void visit(Object? n) {
    if (found != null) return;
    if (n is Map) {
      final section = n['itemSectionRenderer'];
      if (section is Map) {
        final contents = section['contents'];
        if (contents is List && contents.any(_isVideoItem)) {
          found = section;
          return;
        }
      }
      for (final v in n.values) {
        visit(v);
      }
    } else if (n is List) {
      for (final v in n) {
        visit(v);
      }
    }
  }

  visit(node);
  return found;
}

String? _runsText(Object? runs) {
  if (runs is! List) return null;
  final parts = <String>[];
  for (final r in runs) {
    if (r is Map) {
      final t = r['text'];
      if (t is String) parts.add(t);
    }
  }
  return parts.isEmpty ? null : parts.join();
}

void _collect(Object? node, _Collector c) {
  if (node is Map) {
    final lockup = node['lockupViewModel'];
    if (lockup is Map && lockup['contentType'] == 'LOCKUP_CONTENT_TYPE_VIDEO') {
      final id = lockup['contentId']?.toString() ?? '';
      final meta = lockup['metadata']?['lockupMetadataViewModel'];
      final title = (meta?['title']?['content'] ??
              meta?['title']?['simpleText'] ??
              '')
          .toString();
      String? author;
      final rows = meta?['metadata']?['contentMetadataViewModel']?['metadataRows'];
      if (rows is List) {
        for (final row in rows) {
          final parts = row is Map ? row['metadataParts'] : null;
          if (parts is List && parts.isNotEmpty && parts[0] is Map) {
            final p0 = parts[0] as Map;
            final t = p0['text']?['content'] ?? p0['text']?['simpleText'];
            if (t is String && t.isNotEmpty) {
              author = t;
              break;
            }
          }
        }
      }
      c.addVideo(id, title, author: author);
    }

    final pv = node['playlistVideoRenderer'];
    if (pv is Map) {
      final id = pv['videoId']?.toString() ?? '';
      final title = _runsText(pv['title']?['runs']) ??
          pv['title']?['simpleText']?.toString() ??
          '';
      final author = _runsText(pv['ownerText']?['runs']) ??
          _runsText(pv['shortBylineText']?['runs']);
      c.addVideo(id, title, author: author);
    }

    final continuation = node['continuationCommand'];
    if (continuation is Map && continuation['token'] is String) {
      c.addToken(continuation['token'] as String);
    }

    for (final v in node.values) {
      _collect(v, c);
    }
  } else if (node is List) {
    for (final v in node) {
      _collect(v, c);
    }
  }
}

/// Р’РёС‚СЏРіСѓС” JSON-РѕР±'С”РєС‚, С‰Рѕ РїРѕС‡РёРЅР°С”С‚СЊСЃСЏ РїС–СЃР»СЏ [marker], Р· Р±Р°Р»Р°РЅСЃСѓРІР°РЅРЅСЏРј РґСѓР¶РѕРє.
/// РџРѕС‚СЂС–Р±РЅРѕ, Р±Рѕ `ytInitialData` вЂ” С†Рµ РіС–РіР°РЅС‚СЃСЊРєРёР№ JS-РѕР±'С”РєС‚, Р° РЅРµ РѕРєСЂРµРјРёР№ С‚РµРі.
String? _extractJsonObject(String html, String marker) {
  final markerIndex = html.indexOf(marker);
  if (markerIndex < 0) return null;
  final start = html.indexOf('{', markerIndex);
  if (start < 0) return null;
  var depth = 0;
  var inString = false;
  var escaped = false;
  for (var i = start; i < html.length; i++) {
    final ch = html[i];
    if (inString) {
      if (escaped) {
        escaped = false;
      } else if (ch == r'\') {
        escaped = true;
      } else if (ch == '"') {
        inString = false;
      }
    } else if (ch == '"') {
      inString = true;
    } else if (ch == '{') {
      depth++;
    } else if (ch == '}') {
      depth--;
      if (depth == 0) return html.substring(start, i + 1);
    }
  }
  return null;
}

String? _youtubePlaylistTitle(Map data) {
  final direct = data['metadata']?['playlistMetadataRenderer']?['title'];
  if (direct is String && direct.isNotEmpty) return direct;
  final headerRuns =
      data['header']?['playlistHeaderRenderer']?['title']?['runs'];
  return _runsText(headerRuns);
}

Future<Map<String, dynamic>?> _browseContinuation(
  String token, {
  required String apiKey,
  required String clientVersion,
  required String visitorData,
}) async {
  final uri = Uri.parse(
      'https://www.youtube.com/youtubei/v1/browse?key=$apiKey&prettyPrint=false');
  final resp = await http
      .post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'User-Agent': _browserUserAgent,
          'Accept-Language': 'en-US,en;q=0.9',
          'X-YouTube-Client-Name': '1',
          'X-YouTube-Client-Version': clientVersion,
          'X-Goog-Visitor-Id': visitorData,
        },
        body: jsonEncode({
          'context': {
            'client': {
              'clientName': 'WEB',
              'clientVersion': clientVersion,
              'hl': 'en',
              'gl': 'US',
              'visitorData': visitorData,
            }
          },
          'continuation': token,
        }),
      )
      .timeout(const Duration(seconds: 25));
  if (resp.statusCode != 200) return null;
  final decoded = jsonDecode(utf8.decode(resp.bodyBytes, allowMalformed: true));
  return decoded is Map<String, dynamic> ? decoded : null;
}

/// Р§РёС‚Р°С” РїР»РµР№Р»С–СЃС‚ YouTube РЅР°РїСЂСЏРјСѓ Р·С– СЃС‚РѕСЂС–РЅРєРё.
///
/// `youtube_explode_dart` 3.1.0 РЅРµ Р±Р°С‡РёС‚СЊ РІС–РґРµРѕ РІ РЅРѕРІС–Р№ СЂРѕР·РјС–С‚С†С– YouTube
/// (`lockupViewModel` Р·Р°РјС–СЃС‚СЊ `playlistVideoRenderer`) С– РґРѕРґР°С‚РєРѕРІРѕ РІС–РґРєРёРґР°С”
/// РІСЃС– РµР»РµРјРµРЅС‚Рё Р±РµР· `channelId` вЂ” С‚РѕРјСѓ С‚СѓС‚ РІР»Р°СЃРЅРёР№ РїР°СЂСЃРµСЂ + РїР°РіС–РЅР°С†С–СЏ.
Future<ImportedPlaylist> fetchYoutubePlaylist(String url) async {
  final playlistId = youtubePlaylistIdFromUrl(url);
  if (playlistId == null) {
    throw const FormatException('РќРµРєРѕСЂРµРєС‚РЅРµ РїРѕСЃРёР»Р°РЅРЅСЏ РЅР° РїР»РµР№Р»С–СЃС‚ YouTube.');
  }

  final pageUri = Uri.parse(
      'https://www.youtube.com/playlist?list=$playlistId&hl=en&persist_hl=1');
  final resp =
      await http.get(pageUri, headers: _pageHeaders).timeout(
    const Duration(seconds: 25),
  );
  if (resp.statusCode != 200) {
    throw Exception('YouTube РІС–РґРїРѕРІС–РІ РєРѕРґРѕРј ${resp.statusCode}.');
  }
  final html = utf8.decode(resp.bodyBytes, allowMalformed: true);
  final rawData = _extractJsonObject(html, 'ytInitialData');
  if (rawData == null) {
    throw Exception('РќРµ РІРґР°Р»РѕСЃСЏ РїСЂРѕС‡РёС‚Р°С‚Рё СЃС‚РѕСЂС–РЅРєСѓ РїР»РµР№Р»С–СЃС‚Р° YouTube.');
  }
  final data = jsonDecode(rawData) as Map<String, dynamic>;
  final title = _youtubePlaylistTitle(data) ?? 'YouTube РїР»РµР№Р»С–СЃС‚';

  final collector = _Collector();
  final videoSection = _findVideoItemSection(data);
  _collect(videoSection ?? data, collector);
  if (collector.videos.isEmpty) {
    throw Exception(
        'РЈ РїР»РµР№Р»С–СЃС‚С– РЅРµ Р·РЅР°Р№РґРµРЅРѕ РІС–РґРµРѕ. РњРѕР¶Р»РёРІРѕ, РІС–РЅ РїСЂРёРІР°С‚РЅРёР№ Р°Р±Рѕ РїРѕСЂРѕР¶РЅС–Р№.');
  }

  // РџР°РіС–РЅР°С†С–СЏ: СЃС‚РѕСЂС–РЅРєР° РІРјС–С‰СѓС” РґРѕ ~100 РІС–РґРµРѕ, РґР°Р»С– вЂ” continuation.
  if (collector.tokens.isNotEmpty) {
    final apiKey = RegExp(r'"INNERTUBE_API_KEY":"([^"]+)"')
            .firstMatch(html)
            ?.group(1) ??
        'AIzaSyAO_FJ2SlqU8Q4STEHLGCilw_Y9_11qcW8';
    final clientVersion = RegExp(r'"INNERTUBE_CLIENT_VERSION":"([^"]+)"')
            .firstMatch(html)
            ?.group(1) ??
        '2.20240101.00.00';
    final visitorData =
        RegExp(r'"VISITOR_DATA":"([^"]+)"').firstMatch(html)?.group(1) ?? '';

    final tried = <String>{};
    var pages = 0;
    while (pages < 50) {
      pages++;
      String? token;
      for (final t in collector.tokens) {
        if (!tried.contains(t)) {
          token = t;
          break;
        }
      }
      if (token == null) break;
      tried.add(token);

      Map<String, dynamic>? next;
      try {
        next = await _browseContinuation(
          token,
          apiKey: apiKey,
          clientVersion: clientVersion,
          visitorData: visitorData,
        );
      } catch (_) {
        break;
      }
      if (next == null) break;

      final before = collector.videos.length;
      _collect(next, collector);
      // РЎС‚РѕСЂС–РЅРєР° Р±РµР· РЅРѕРІРёС… РІС–РґРµРѕ вЂ” РґР°Р»С– Р№С‚Рё РЅРµРјР° СЃРµРЅСЃСѓ (Р·Р°С…РёСЃС‚ РІС–Рґ С†РёРєР»С–РІ
      // РЅР° С‚РѕРєРµРЅР°С… Р±Р»РѕРєСѓ В«СЂРµРєРѕРјРµРЅРґРѕРІР°РЅС–В»).
      if (collector.videos.length == before) break;
    }
  }

  final firstId = collector.videos.first.videoId;
  return ImportedPlaylist(
    title: title,
    source: 'YouTube',
    entries: List.unmodifiable(collector.videos),
    coverUrl: firstId == null
        ? null
        : 'https://i.ytimg.com/vi/$firstId/hqdefault.jpg',
  );
}

// ---------------------------------------------------------------------------
// Spotify
// ---------------------------------------------------------------------------

String? _spotifyEmbedJson(String html) {
  final match = RegExp(
    r'<script id="__NEXT_DATA__" type="application/json">(.*?)</script>',
    dotAll: true,
  ).firstMatch(html);
  return match?.group(1);
}

/// Р§РёС‚Р°С” РїСѓР±Р»С–С‡РЅРёР№ РїР»РµР№Р»С–СЃС‚/Р°Р»СЊР±РѕРј Spotify С‡РµСЂРµР· embed-СЃС‚РѕСЂС–РЅРєСѓ
/// (РЅРµ РїРѕС‚СЂРµР±СѓС” Client ID/Secret С– РІС…РѕРґСѓ РІ Р°РєР°СѓРЅС‚).
///
/// Spotify РЅРµ РІС–РґРґР°С” YouTube-ID, С‚РѕРјСѓ РєРѕР¶РµРЅ С‚СЂРµРє РїРѕС‚С–Рј С€СѓРєР°С”С‚СЊСЃСЏ РЅР° YouTube
/// Р·Р° Р·Р°РїРёС‚РѕРј В«РЅР°Р·РІР° + РІРёРєРѕРЅР°РІС†С–В».
Future<ImportedPlaylist> fetchSpotifyPlaylist(String url) async {
  final link = spotifyLinkFromUrl(url);
  if (link == null || (link.kind != 'playlist' && link.kind != 'album')) {
    throw const FormatException('РќРµРєРѕСЂРµРєС‚РЅРµ РїРѕСЃРёР»Р°РЅРЅСЏ РЅР° РїР»РµР№Р»С–СЃС‚ Spotify.');
  }

  final embedUri =
      Uri.parse('https://open.spotify.com/embed/${link.kind}/${link.id}');
  final resp =
      await http.get(embedUri, headers: _pageHeaders).timeout(
    const Duration(seconds: 25),
  );
  if (resp.statusCode != 200) {
    throw Exception('Spotify РІС–РґРїРѕРІС–РІ РєРѕРґРѕРј ${resp.statusCode}.');
  }
  final html = utf8.decode(resp.bodyBytes, allowMalformed: true);
  final rawJson = _spotifyEmbedJson(html);
  if (rawJson == null) {
    throw Exception('РќРµ РІРґР°Р»РѕСЃСЏ РїСЂРѕС‡РёС‚Р°С‚Рё СЃС‚РѕСЂС–РЅРєСѓ РїР»РµР№Р»С–СЃС‚Р° Spotify.');
  }

  final data = jsonDecode(rawJson) as Map<String, dynamic>;
  final entity = data['props']?['pageProps']?['state']?['data']?['entity'];
  if (entity is! Map) {
    throw Exception('Spotify РЅРµ РїРѕРІРµСЂРЅСѓРІ РґР°РЅС– РїР»РµР№Р»С–СЃС‚Р°.');
  }

  final title = (entity['name'] ?? entity['title'] ?? 'Spotify РїР»РµР№Р»С–СЃС‚')
      .toString();
  final trackList = entity['trackList'];
  if (trackList is! List || trackList.isEmpty) {
    throw Exception('РЈ РїР»РµР№Р»С–СЃС‚С– Spotify РЅРµ Р·РЅР°Р№РґРµРЅРѕ С‚СЂРµРєС–РІ.');
  }

  final entries = <ImportedTrack>[];
  for (final item in trackList) {
    if (item is! Map) continue;
    final trackTitle = (item['title'] ?? '').toString().trim();
    final subtitle = (item['subtitle'] ?? '').toString().trim();
    if (trackTitle.isEmpty) continue;
    final query = subtitle.isEmpty ? trackTitle : '$trackTitle $subtitle';
    entries.add(ImportedTrack(
      videoId: null,
      query: query,
      title: trackTitle,
      author: subtitle.isEmpty ? null : subtitle,
    ));
  }
  if (entries.isEmpty) {
    throw Exception('РЈ РїР»РµР№Р»С–СЃС‚С– Spotify РЅРµ Р·РЅР°Р№РґРµРЅРѕ С‚СЂРµРєС–РІ.');
  }

  String? coverUrl;
  final sources = entity['coverArt']?['sources'];
  if (sources is List && sources.isNotEmpty && sources.first is Map) {
    coverUrl = (sources.first as Map)['url']?.toString();
  }

  return ImportedPlaylist(
    title: title,
    source: 'Spotify',
    entries: List.unmodifiable(entries),
    coverUrl: coverUrl,
  );
}
