import 'dart:io';
import 'package:flutter/material.dart';
import '../download_core.dart';
import '../youtube_playlist.dart';
import '../theme/app_palette.dart';
import '../ui/ui.dart';

class DownloadTab extends StatelessWidget {
  final VoidCallback onSongAdded;
  const DownloadTab({super.key, required this.onSongAdded});

  @override
  // bottom:false — нижній відступ уже дає Scaffold (bottomSheet + навігація).
  Widget build(BuildContext context) => SafeArea(bottom: false, child: Column(children: [
    Padding(
      padding: const EdgeInsets.fromLTRB(UiSpace.x5, UiSpace.x5, UiSpace.x5, UiSpace.x4),
      child: UiPageHeader(
        title: 'Завантажити',
        subtitle: 'pro420x1kmuxsk v6.2.1',
      ),
    ),
    Expanded(child: UniversalDownloader(onSongAdded: onSongAdded)),
  ]));
}

class UniversalDownloader extends StatefulWidget {
  final VoidCallback onSongAdded;
  const UniversalDownloader({super.key, required this.onSongAdded});

  @override
  State<UniversalDownloader> createState() => _UniversalDownloaderState();
}

class _UniversalDownloaderState extends State<UniversalDownloader> {
  final _ctrl = TextEditingController();
  final _folderCtrl = TextEditingController();
  bool _loading = false;
  bool _fetching = false;
  String _status = '';
  String? _thumbUrl;
  double _progress = 0;
  String _progressText = '';

  /// Розпізнаний плейліст (YouTube/Spotify) і вибрані індекси треків.
  ImportedPlaylist? _playlist;
  final Set<int> _selected = {};

  @override
  void dispose() {
    _ctrl.dispose();
    _folderCtrl.dispose();
    super.dispose();
  }

  String get _url => _ctrl.text.trim();
  bool get _isSpotify => isSpotifyPlaylistUrl(_url);
  bool get _isYtPlaylist => isYoutubePlaylistUrl(_url);
  bool get _isPlaylist => _isSpotify || _isYtPlaylist;
  bool get _isYtVideo =>
      !_isPlaylist && (_url.contains('youtube.com') || _url.contains('youtu.be'));
  bool get _isTt => _url.contains('tiktok.com');

  String get _detectedType {
    if (_url.isEmpty) return '';
    if (_isTt) return 'TikTok відео';
    if (_isYtPlaylist) return 'YouTube плейліст';
    if (_isSpotify) {
      final link = spotifyLinkFromUrl(_url);
      return link?.kind == 'album' ? 'Spotify альбом' : 'Spotify плейліст';
    }
    if (_isYtVideo) return 'YouTube відео';
    return '';
  }

  void _onUrlChanged(String _) {
    setState(() {
      // Посилання змінилось — старий розпізнаний плейліст більше не актуальний.
      _playlist = null;
      _selected.clear();
      _status = '';
      _progress = 0;
      _progressText = '';
      _thumbUrl = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final type = _detectedType;
    final pl = _playlist;
    final busy = _loading || _fetching;
    return SingleChildScrollView(padding: const EdgeInsets.all(UiSpace.x5), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        UiTextField(
          controller: _ctrl,
          hint: 'Вставте посилання YouTube, Spotify або TikTok',
          icon: Icons.link_rounded,
          height: 52,
          onChanged: _onUrlChanged,
          onSubmitted: (_) => _isPlaylist ? _fetchPlaylist() : _download(),
        ),
        if (type.isNotEmpty) ...[
          const SizedBox(height: UiSpace.x3),
          UiChip(
            label: 'Визначено: $type',
            icon: Icons.auto_awesome_rounded,
            color: AppPalette.accent,
          ),
        ],
        if (_isSpotify && pl == null) ...[
          const SizedBox(height: UiSpace.x3),
          const UiNotice(
            icon: Icons.info_outline_rounded,
            text: 'Spotify не віддає аудіо напряму: кожен трек буде знайдено '
                'на YouTube за назвою та виконавцем.',
            tone: UiTone.info,
          ),
        ],
        const SizedBox(height: UiSpace.x4),

        // Основна дія: плейліст спершу показує список треків.
        if (_isPlaylist && pl == null)
          UiButton(
            label: _fetching ? 'Отримую список...' : 'Отримати список треків',
            icon: _fetching ? null : Icons.playlist_add_rounded,
            variant: UiButtonVariant.primary,
            expand: true,
            height: 50,
            onPressed: busy ? null : _fetchPlaylist,
          )
        else if (!_isPlaylist)
          UiButton(
            label: _loading ? 'Завантаження... $_progressText' : 'Завантажити',
            icon: _loading ? null : Icons.download_rounded,
            variant: UiButtonVariant.primary,
            expand: true,
            height: 50,
            onPressed: _loading ? null : _download,
          ),

        if (_loading && _progress > 0) ...[
          const SizedBox(height: UiSpace.x3),
          UiProgressBar(value: _progress, height: 8),
          const SizedBox(height: UiSpace.x2),
          Text('${(_progress * 100).toInt()}%  $_progressText', style: UiText.caption),
        ],

        if (pl != null) ...[
          const SizedBox(height: UiSpace.x4),
          ..._buildPlaylistSection(pl),
        ],

        if (_thumbUrl != null && pl == null) ...[
          const SizedBox(height: UiSpace.x4),
          ClipRRect(
            borderRadius: BorderRadius.circular(UiRadius.xl),
            child: Image.network(_thumbUrl!, width: double.infinity, height: 170, fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox.shrink()),
          ),
        ],
        if (_status.isNotEmpty) ...[
          const SizedBox(height: UiSpace.x3),
          UiSurface(
            tone: UiTone.raised,
            padding: const EdgeInsets.all(UiSpace.x4),
            child: Text(_status,
              style: TextStyle(color: AppPalette.onSurface, fontSize: 13, height: 1.6)),
          ),
        ],
      ]));
  }

  List<Widget> _buildPlaylistSection(ImportedPlaylist pl) {
    return [
      UiSurface(
        tone: UiTone.raised,
        padding: const EdgeInsets.all(UiSpace.x3),
        child: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(UiRadius.sm),
            child: SizedBox(
              width: 54,
              height: 54,
              child: pl.coverUrl == null
                  ? UiIconBadge(icon: Icons.queue_music_rounded, color: AppPalette.accent, size: 54)
                  : Image.network(pl.coverUrl!, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => UiIconBadge(
                          icon: Icons.queue_music_rounded,
                          color: AppPalette.accent,
                          size: 54)),
            ),
          ),
          const SizedBox(width: UiSpace.x3),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(pl.title,
              style: TextStyle(color: AppPalette.onSurface, fontSize: 14, fontWeight: FontWeight.w600),
              maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            Text('${pl.source} • ${pl.length} треків', style: UiText.caption),
          ])),
        ]),
      ),
      const SizedBox(height: UiSpace.x4),
      UiTextField(
        controller: _folderCtrl,
        hint: 'Назва папки для треків',
        icon: Icons.folder_rounded,
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: UiSpace.x3),
      Row(children: [
        Expanded(
          child: Text('Вибрано ${_selected.length} з ${pl.length}', style: UiText.caption),
        ),
        UiButton(
          label: 'Усі',
          variant: UiButtonVariant.ghost,
          compact: true,
          onPressed: _loading
              ? null
              : () => setState(() {
                    _selected
                      ..clear()
                      ..addAll(List.generate(pl.length, (i) => i));
                  }),
        ),
        const SizedBox(width: UiSpace.x2),
        UiButton(
          label: 'Жодного',
          variant: UiButtonVariant.ghost,
          compact: true,
          onPressed: _loading ? null : () => setState(_selected.clear),
        ),
      ]),
      const SizedBox(height: UiSpace.x2),
      UiSurface(
        tone: UiTone.sunken,
        padding: const EdgeInsets.symmetric(vertical: UiSpace.x1),
        child: Column(children: [
          for (var i = 0; i < pl.entries.length; i++) _buildTrackRow(i, pl.entries[i]),
        ]),
      ),
      const SizedBox(height: UiSpace.x3),
      UiButton(
        label: _loading
            ? 'Завантаження... $_progressText'
            : 'Завантажити вибрані (${_selected.length})',
        icon: _loading ? null : Icons.download_rounded,
        variant: UiButtonVariant.primary,
        expand: true,
        height: 50,
        onPressed: (_loading || _selected.isEmpty) ? null : _downloadSelected,
      ),
    ];
  }

  Widget _buildTrackRow(int index, ImportedTrack track) {
    final selected = _selected.contains(index);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _loading
            ? null
            : () => setState(() {
                  if (!_selected.remove(index)) _selected.add(index);
                }),
        hoverColor: AppPalette.surfaceHover,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: UiSpace.x3, vertical: UiSpace.x2),
          child: Row(children: [
            SizedBox(
              width: 26,
              child: Text('${index + 1}', style: UiText.tiny, textAlign: TextAlign.right),
            ),
            const SizedBox(width: UiSpace.x2),
            Icon(
              selected ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
              size: 18,
              color: selected ? AppPalette.accent : AppPalette.textFaint,
            ),
            const SizedBox(width: UiSpace.x2),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(track.title,
                  style: TextStyle(
                    color: AppPalette.onSurface,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
                if (track.author != null && track.author!.isNotEmpty)
                  Text(track.author!,
                    style: UiText.tiny,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Future<void> _fetchPlaylist() async {
    if (_isPlaylist == false) return;
    setState(() {
      _fetching = true;
      _status = 'Отримую плейліст...';
      _progress = 0;
      _progressText = '';
    });
    try {
      final pl = await fetchPlaylistByUrl(_url);
      if (!mounted) return;
      setState(() {
        _playlist = pl;
        _selected
          ..clear()
          ..addAll(List.generate(pl.length, (i) => i));
        _folderCtrl.text = sanitizeMediaName(pl.title, maxLength: 60);
        _status = 'Знайдено: "${pl.title}" — ${pl.length} треків';
        _thumbUrl = pl.coverUrl;
        _fetching = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _status = '❌ $e';
        _fetching = false;
      });
    }
  }

  Future<void> _downloadSelected() async {
    final pl = _playlist;
    if (pl == null || _selected.isEmpty) return;
    final indices = _selected.toList()..sort();
    final folder = sanitizeMediaName(_folderCtrl.text, maxLength: 60);

    setState(() {
      _loading = true;
      _status = 'Підготовка...';
      _progress = 0;
      _progressText = '0/${indices.length}';
    });

    final base = await getMusicDir();
    final dir = Directory('${base.path}/$folder');
    if (!await dir.exists()) await dir.create(recursive: true);

    final yt = createYoutubeExplode();
    var ok = 0;
    var failed = 0;
    final savedPaths = <String>[];
    try {
      for (var n = 0; n < indices.length; n++) {
        if (!mounted) break;
        final track = pl.entries[indices[n]];
        setState(() {
          _status = '[${n + 1}/${indices.length}] ${track.title}';
          _progress = n / indices.length;
          _progressText = '${n + 1}/${indices.length}';
        });

        var lastPercent = -1;
        final path = await downloadPlaylistTrack(
          track,
          targetDir: dir,
          youtube: yt,
          onProgress: (message, p) {
            if (!mounted) return;
            final overall = (n + p.clamp(0.0, 1.0)) / indices.length;
            final percent = (overall * 100).floor();
            if (percent == lastPercent) return;
            lastPercent = percent;
            setState(() {
              _status = '[${n + 1}/${indices.length}] ${track.title}\n$message';
              _progress = overall;
            });
          },
        );
        if (path != null) {
          ok++;
          savedPaths.add(path);
        } else {
          failed++;
        }
      }

      // Створюємо/оновлюємо плейлист зі завантаженими треками, щоб імпорт
      // було видно в розділі «Плейлисти» після перечитування бібліотеки.
      var playlistSaved = false;
      if (ok > 0) {
        try {
          await saveDownloadedPlaylist(folder, savedPaths);
          playlistSaved = true;
        } catch (_) {}
      }

      if (!mounted) return;
      setState(() {
        _status = '✅ Завантажено: $ok з ${indices.length} треків\n'
            'Папка: $folder'
            '${playlistSaved ? '\nПлейлист «$folder» збережено' : ''}'
            '${failed > 0 ? '\n⚠️ Не вдалося: $failed' : ''}';
        _progress = 1.0;
        _progressText = '';
        _loading = false;
      });
      if (ok > 0) widget.onSongAdded();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _status = '❌ Помилка: $e';
        _loading = false;
        _progress = 0;
      });
    } finally {
      yt.close();
    }
  }

  Future<void> _download() async {
    final url = _url;
    if (url.isEmpty) { setState(() => _status = '⚠️ Вставте посилання'); return; }
    if (_isPlaylist) { await _fetchPlaylist(); return; }
    if (_isYtVideo) {
      await _downloadYtVideo(url);
    } else if (_isTt) {
      await _downloadTikTok(url);
    } else {
      setState(() => _status =
          '⚠️ Не розпізнано. Підтримується: YouTube-відео, плейліст YouTube/Spotify, TikTok');
    }
  }

  Future<void> _downloadYtVideo(String url) async {
    setState(() { _loading = true; _status = 'Підключаюсь...'; _progress = 0.05; _thumbUrl = null; });
    try {
      // Показуємо мініатюру якомога раніше (окремим швидким запитом),
      // сама логіка завантаження — у спільній download_core.dart,
      // яку так само використовує відновлення з Google Drive.
      final yt = createYoutubeExplode();
      try {
        final video = await yt.videos.get(url);
        if (mounted) setState(() => _thumbUrl = video.thumbnails.highResUrl);
      } catch (_) {} finally { yt.close(); }

      final path = await downloadYoutubeVideo(url, onProgress: (status, progress) {
        if (mounted) setState(() { _status = status; _progress = progress; });
      });

      if (path != null) {
        widget.onSongAdded();
      } else {
        setState(() => _loading = false);
      }
      if (mounted && path != null) setState(() => _loading = false);
    } catch (e) {
      setState(() { _status = '❌ Помилка: $e'; _loading = false; _progress = 0; });
    }
  }

  Future<void> _downloadTikTok(String url) async {
    setState(() { _loading = true; _status = 'Підключаюсь до TikTok...'; _progress = 0.05; _thumbUrl = null; });
    try {
      final path = await downloadTikTokVideo(url, onProgress: (status, progress) {
        if (mounted) setState(() { _status = status; _progress = progress; });
      });
      if (path != null) {
        widget.onSongAdded();
      }
      if (mounted) setState(() => _loading = false);
    } catch (e) {
      setState(() { _status = '❌ Помилка: $e'; _loading = false; _progress = 0; });
    }
  }
}
