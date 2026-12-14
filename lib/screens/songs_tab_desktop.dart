import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import '../models/song.dart';
import '../config/app_config.dart';
import '../google_drive_service.dart';
import 'backup_screen.dart';
import 'package:image_picker/image_picker.dart';
import '../theme/app_theme.dart';
import '../theme/app_palette.dart';
import '../platform_utils.dart';
import '../win_theme.dart';
import '../ui/ui.dart';

// ================================================================
// SONGS TAB DESKTOP
// ================================================================
class SongsTabDesktop extends StatefulWidget {
  final List<Song> songs;
  final List<MusicPlaylist> playlists;
  final Song? currentSong;
  final Function(Song) onPlay;
  final Function(Song, MusicPlaylist) onPlayPlaylist;
  final VoidCallback onRefresh;
  final bool editMode;
  final VoidCallback onToggleEdit;
  final Function(Song, {bool inPlaylist}) onSongMenu;
  final VoidCallback onCreatePlaylist;
  final Function(MusicPlaylist) onDeletePlaylist;
  final VoidCallback onVersionTap;
  final VoidCallback onSettings;

  const SongsTabDesktop({super.key,
    required this.songs, required this.playlists, this.currentSong,
    required this.onPlay, required this.onPlayPlaylist, required this.onRefresh,
    required this.editMode, required this.onToggleEdit, required this.onSongMenu,
    required this.onCreatePlaylist, required this.onDeletePlaylist,
    required this.onVersionTap, required this.onSettings});

  @override
  State<SongsTabDesktop> createState() => _SongsTabDesktopState();
}

class _SongsTabDesktopState extends State<SongsTabDesktop> {
  MusicPlaylist? _selectedPlaylist;
  String _searchQuery = '';
  final _searchCtrl = TextEditingController();

  List<Song> get _visibleSongs {
    final songs = _selectedPlaylist == null ? widget.songs : _selectedPlaylist!.songs;
    if (_searchQuery.isEmpty) return songs;
    return songs.where((s) =>
      s.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
      s.artist.toLowerCase().contains(_searchQuery.toLowerCase())).toList();
  }

  @override
  void dispose() { _searchCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Row(children: [
        _DesktopSidebar(
          playlists: widget.playlists,
          selectedPlaylist: _selectedPlaylist,
          currentSong: widget.currentSong,
          onSelectAll: () => setState(() => _selectedPlaylist = null),
          onSelectPlaylist: (pl) => setState(() => _selectedPlaylist = pl),
          onCreatePlaylist: widget.onCreatePlaylist,
          onDeletePlaylist: widget.onDeletePlaylist,
          onRefresh: widget.onRefresh,
          onSettings: widget.onSettings,
          onVersionTap: widget.onVersionTap,
          testMode: AppConfig.testMode),
        Container(width: 1, color: AppPalette.outline),
        Expanded(
          child: Column(children: [
            _DesktopHeader(
              title: _selectedPlaylist?.name ?? 'Всі пісні',
              count: _visibleSongs.length,
              editMode: widget.editMode,
              onToggleEdit: widget.onToggleEdit,
              searchCtrl: _searchCtrl,
              onSearch: (q) => setState(() => _searchQuery = q),
            ),
            Expanded(
              child: _visibleSongs.isEmpty
                  ? UiEmptyState(
                      icon: _searchQuery.isNotEmpty
                          ? Icons.search_off_rounded
                          : Icons.music_off_rounded,
                      title: _searchQuery.isNotEmpty ? 'Нічого не знайдено' : 'Немає пісень',
                      subtitle: _searchQuery.isNotEmpty
                          ? 'Спробуй інший пошук'
                          : 'Завантаж або імпортуй музику',
                      actionLabel: _searchQuery.isNotEmpty ? 'Очистити пошук' : null,
                      onAction: _searchQuery.isNotEmpty
                          ? () {
                              _searchCtrl.clear();
                              setState(() => _searchQuery = '');
                            }
                          : null,
                    )
                  : _DesktopSongsTable(
                      songs: _visibleSongs,
                      currentSong: widget.currentSong,
                      editMode: widget.editMode,
                      onPlay: (s) => _selectedPlaylist == null
                          ? widget.onPlay(s)
                          : widget.onPlayPlaylist(s, _selectedPlaylist!),
                      onMenu: (s) => widget.onSongMenu(s, inPlaylist: _selectedPlaylist != null)),
            ),
          ]),
        ),
      ]);
}

// ================================================================
// SIDEBAR
// ================================================================
class _DesktopSidebar extends StatelessWidget {
  final List<MusicPlaylist> playlists;
  final MusicPlaylist? selectedPlaylist;
  final Song? currentSong;
  final VoidCallback onSelectAll, onCreatePlaylist, onRefresh, onVersionTap, onSettings;
  final Function(MusicPlaylist) onSelectPlaylist, onDeletePlaylist;
  final bool testMode;

  const _DesktopSidebar({
    required this.playlists,
    this.selectedPlaylist,
    this.currentSong,
    required this.onSelectAll,
    required this.onSelectPlaylist,
    required this.onCreatePlaylist,
    required this.onDeletePlaylist,
    required this.onRefresh,
    required this.onVersionTap,
    required this.onSettings,
    required this.testMode,
  });

  @override
  Widget build(BuildContext context) => Container(
        width: UiSizes.sidebar,
        color: AppPalette.surface,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(UiSpace.x4, UiSpace.x4, UiSpace.x3, UiSpace.x2),
              child: Row(
                children: [
                  if (AppConfig.avatarPath != null) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(UiRadius.xs),
                      child: Image.file(
                        File(AppConfig.avatarPath!),
                        width: 22,
                        height: 22,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: UiSpace.x2),
                  ],
                  Expanded(
                    child: Text(
                      AppConfig.displayName,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppPalette.onSurface,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  GestureDetector(
                    onTap: onVersionTap,
                    child: UiChip(label: 'v6.2.0', color: AppPalette.textMuted),
                  ),
                ],
              ),
            ),
            if (testMode)
              Padding(
                padding: const EdgeInsets.fromLTRB(UiSpace.x3, 0, UiSpace.x3, UiSpace.x2),
                child: UiChip(
                  label: 'TEST MODE',
                  icon: Icons.science_rounded,
                  color: AppPalette.warmAccent,
                ),
              ),
            _SidebarItem(
              icon: Icons.music_note_rounded,
              label: 'Всі пісні',
              active: selectedPlaylist == null,
              onTap: onSelectAll,
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: UiSpace.x3, vertical: UiSpace.x2),
              child: UiDivider(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(UiSpace.x4, 0, UiSpace.x2, UiSpace.x1),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'ПЛЕЙЛІСТИ',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                        color: AppPalette.textMuted,
                      ),
                    ),
                  ),
                  UiIconButton(
                    icon: Icons.add_rounded,
                    iconSize: 16,
                    tooltip: 'Новий плейліст',
                    color: AppPalette.accent,
                    onPressed: onCreatePlaylist,
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(top: UiSpace.x1, bottom: UiSpace.x2),
                children: playlists.map((pl) {
                  final hasActive = pl.songs.any((s) => s.filePath == currentSong?.filePath);
                  return _SidebarItem(
                    icon: Icons.queue_music_rounded,
                    label: pl.name,
                    count: pl.songs.length,
                    active: selectedPlaylist?.name == pl.name,
                    hasActive: hasActive,
                    onTap: () => onSelectPlaylist(pl),
                    onDelete: () => onDeletePlaylist(pl),
                  );
                }).toList(),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: UiSpace.x3),
              child: UiDivider(),
            ),
            Padding(
              padding: const EdgeInsets.all(UiSpace.x3),
              child: UiButton(
                label: 'Оновити',
                icon: Icons.refresh_rounded,
                compact: true,
                expand: true,
                onPressed: onRefresh,
              ),
            ),
          ],
        ),
      );
}

class _SidebarItem extends StatefulWidget {
  final IconData icon;
  final String label;
  final int? count;
  final bool active, hasActive;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  const _SidebarItem({
    required this.icon,
    required this.label,
    this.count,
    required this.active,
    this.hasActive = false,
    required this.onTap,
    this.onDelete,
  });

  @override
  State<_SidebarItem> createState() => _SidebarItemState();
}

class _SidebarItemState extends State<_SidebarItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: UiSpace.x2, vertical: 1),
          child: GestureDetector(
            onTap: widget.onTap,
            child: AnimatedContainer(
              duration: UiDuration.fast,
              padding: const EdgeInsets.symmetric(horizontal: UiSpace.x2, vertical: 7),
              decoration: BoxDecoration(
                color: widget.active
                    ? AppPalette.accentSoft
                    : (_hovered ? AppPalette.surfaceHover : Colors.transparent),
                borderRadius: BorderRadius.circular(UiRadius.sm),
                border: widget.active ? Border.all(color: AppPalette.accentBorder) : null,
              ),
              child: Row(
                children: [
                  Icon(
                    widget.icon,
                    color: widget.active
                        ? AppPalette.accent
                        : widget.hasActive
                            ? AppPalette.accent.withOpacity(0.65)
                            : AppPalette.textGhost,
                    size: 15,
                  ),
                  const SizedBox(width: UiSpace.x2),
                  Expanded(
                    child: Text(
                      widget.label,
                      style: TextStyle(
                        color: widget.active ? AppPalette.onSurface : AppPalette.textSecondary,
                        fontSize: 13,
                        fontWeight: widget.active ? FontWeight.w600 : FontWeight.normal,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (widget.count != null)
                    Text('${widget.count}', style: TextStyle(color: AppPalette.textFaint, fontSize: 11)),
                  if (widget.onDelete != null && (_hovered || widget.active)) ...[
                    const SizedBox(width: UiSpace.x1),
                    GestureDetector(
                      onTap: widget.onDelete,
                      child: Icon(Icons.close_rounded, color: AppPalette.textFaint, size: 13),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
}

// ================================================================
// HEADER
// ================================================================
class _DesktopHeader extends StatelessWidget {
  final String title;
  final int count;
  final bool editMode;
  final VoidCallback onToggleEdit;
  final TextEditingController searchCtrl;
  final Function(String) onSearch;

  const _DesktopHeader({
    required this.title,
    required this.count,
    required this.editMode,
    required this.onToggleEdit,
    required this.searchCtrl,
    required this.onSearch,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(UiSpace.x6, UiSpace.x3, UiSpace.x6, UiSpace.x3),
        decoration: BoxDecoration(
          color: AppPalette.surface.withOpacity(AppPalette.light ? 0.35 : 0.25),
          border: Border(bottom: BorderSide(color: AppPalette.outline)),
        ),
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppPalette.onSurface,
                  ),
                ),
                Text('$count пісень', style: UiText.caption),
              ],
            ),
            const SizedBox(width: UiSpace.x5),
            Expanded(child: UiSearchField(controller: searchCtrl, onChanged: onSearch)),
            const SizedBox(width: UiSpace.x3),
            UiButton(
              label: editMode ? 'Готово' : 'Редагувати',
              icon: editMode ? Icons.check_rounded : Icons.edit_rounded,
              variant: editMode ? UiButtonVariant.primary : UiButtonVariant.secondary,
              compact: true,
              onPressed: onToggleEdit,
            ),
          ],
        ),
      );
}

// ================================================================
// SONGS TABLE
// ================================================================
class _DesktopSongsTable extends StatelessWidget {
  final List<Song> songs;
  final Song? currentSong;
  final bool editMode;
  final Function(Song) onPlay, onMenu;

  const _DesktopSongsTable({
    required this.songs,
    this.currentSong,
    required this.editMode,
    required this.onPlay,
    required this.onMenu,
  });

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(UiSpace.x6, UiSpace.x2, UiSpace.x6, UiSpace.x2),
            child: Row(
              children: [
                const SizedBox(width: 80),
                Expanded(flex: 3, child: Text('#  НАЗВА', style: UiText.sectionLabel)),
                Expanded(flex: 2, child: Text('ВИКОНАВЕЦЬ', style: UiText.sectionLabel)),
                const SizedBox(width: 32),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: UiSpace.x6),
            child: UiDivider(),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: UiSpace.x1),
              itemCount: songs.length,
              itemBuilder: (_, i) => _SongRow(
                index: i + 1,
                song: songs[i],
                active: currentSong?.filePath == songs[i].filePath,
                editMode: editMode,
                onPlay: () => onPlay(songs[i]),
                onMenu: () => onMenu(songs[i]),
              ),
            ),
          ),
        ],
      );
}

class _SongRow extends StatefulWidget {
  final int index;
  final Song song;
  final bool active, editMode;
  final VoidCallback onPlay, onMenu;

  const _SongRow({
    required this.index,
    required this.song,
    required this.active,
    required this.editMode,
    required this.onPlay,
    required this.onMenu,
  });

  @override
  State<_SongRow> createState() => _SongRowState();
}

class _SongRowState extends State<_SongRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onPlay,
          child: AnimatedContainer(
            duration: UiDuration.fast,
            margin: const EdgeInsets.symmetric(horizontal: UiSpace.x3, vertical: 1),
            padding: const EdgeInsets.symmetric(horizontal: UiSpace.x3, vertical: 6),
            decoration: BoxDecoration(
              color: widget.active
                  ? AppPalette.accentSoft
                  : (_hovered ? AppPalette.surfaceHover : Colors.transparent),
              borderRadius: BorderRadius.circular(UiRadius.sm),
              // Межа є завжди (прозора в неактивному стані), щоб при виборі
              // рядка контент не зсувався на 1px через появу Border.
              border: Border.all(
                color: widget.active ? AppPalette.accentBorder : Colors.transparent,
              ),
            ),
            child: Row(
              children: [
                _DesktopCover(coverPath: widget.song.coverPath, active: widget.active, size: 36),
                const SizedBox(width: UiSpace.x3),
                SizedBox(
                  width: 24,
                  child: _hovered || widget.active
                      ? Icon(
                          widget.active ? Icons.pause_rounded : Icons.play_arrow_rounded,
                          color: AppPalette.accent,
                          size: 18,
                        )
                      : Text('${widget.index}', style: TextStyle(color: AppPalette.textFaint, fontSize: 12)),
                ),
                const SizedBox(width: UiSpace.x2),
                Expanded(
                  flex: 3,
                  child: Text(
                    widget.song.title,
                    style: TextStyle(
                      color: widget.active ? AppPalette.accent : AppPalette.onSurface,
                      fontSize: 13,
                      fontWeight: widget.active ? FontWeight.w600 : FontWeight.normal,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    widget.song.artist,
                    style: TextStyle(color: AppPalette.textMuted, fontSize: 12),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                SizedBox(
                  width: 32,
                  child: (_hovered || widget.editMode)
                      ? GestureDetector(
                          onTap: widget.onMenu,
                          child: Icon(Icons.more_horiz_rounded, color: AppPalette.textFaint, size: 18),
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      );
}

class _DesktopCover extends StatelessWidget {
  final String? coverPath;
  final bool active;
  final double size;

  const _DesktopCover({this.coverPath, required this.active, required this.size});

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cacheWidth = (size * dpr).round().clamp(32, 512);
    return ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.2),
        child: coverPath != null
            ? Image.file(
                File(coverPath!),
                width: size,
                height: size,
                fit: BoxFit.cover,
                // Декодуємо обкладинку під фактичний розмір (36–52 px), а не
                // в оригінальній роздільній здатності — інакше прокрутка
                // списку з великими обкладинками смикається.
                cacheWidth: cacheWidth,
              )
            : Container(
                width: size,
                height: size,
                color: active ? AppPalette.accentSoft : AppPalette.surfaceSunken,
                child: Icon(
                  Icons.music_note_rounded,
                  color: active ? AppPalette.accent : AppPalette.textGhost,
                  size: size * 0.46,
                ),
              ),
      );
  }
}

// ================================================================
// PLAYER BAR
// ================================================================
class AeroPlayerBar extends StatelessWidget {
  final Song song;
  final bool isPlaying;
  final Duration position, duration;
  final VoidCallback onPlayPause, onNext, onPrev, onStop, onMinimize;
  final Function(Duration)? onSeek;

  const AeroPlayerBar({
    super.key,
    required this.song,
    required this.isPlaying,
    required this.position,
    required this.duration,
    required this.onPlayPause,
    required this.onNext,
    required this.onPrev,
    required this.onStop,
    required this.onMinimize,
    this.onSeek,
  });

  String _fmt(Duration d) => '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final progress = duration.inMilliseconds > 0
        ? (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;

    return UiSurface(
      margin: const EdgeInsets.fromLTRB(UiSpace.x3, 0, UiSpace.x3, UiSpace.x2),
      tone: UiTone.raised,
      radius: UiRadius.lg,
      shadow: true,
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              void handleSeek(double dx) {
                if (onSeek == null || duration.inMilliseconds <= 0) return;
                final fraction = (dx / constraints.maxWidth).clamp(0.0, 1.0);
                onSeek!(Duration(milliseconds: (fraction * duration.inMilliseconds).round()));
              }

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => handleSeek(d.localPosition.dx),
                onHorizontalDragUpdate: (d) => handleSeek(d.localPosition.dx),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                    child: UiProgressBar(value: progress, height: 3),
                  ),
                ),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: UiSpace.x4, vertical: UiSpace.x2),
            child: Row(
              children: [
                _DesktopCover(coverPath: song.coverPath, active: true, size: 38),
                const SizedBox(width: UiSpace.x3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        song.title,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: AppPalette.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text('${_fmt(position)} / ${_fmt(duration)}', style: UiText.tiny),
                    ],
                  ),
                ),
                UiIconButton(
                  icon: Icons.skip_previous_rounded,
                  tooltip: 'Попередня',
                  onPressed: onPrev,
                  iconSize: 21,
                ),
                const SizedBox(width: UiSpace.x1),
                UiPlayButton(isPlaying: isPlaying, onPressed: onPlayPause, size: 36),
                const SizedBox(width: UiSpace.x1),
                UiIconButton(
                  icon: Icons.skip_next_rounded,
                  tooltip: 'Наступна',
                  onPressed: onNext,
                  iconSize: 21,
                ),
                const SizedBox(width: UiSpace.x2),
                UiIconButton(
                  icon: Icons.close_rounded,
                  tooltip: 'Зупинити',
                  onPressed: onStop,
                  iconSize: 17,
                ),
                UiIconButton(
                  icon: Icons.remove_rounded,
                  tooltip: 'Згорнути',
                  onPressed: onMinimize,
                  iconSize: 17,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ================================================================
// BOTTOM NAV
// ================================================================
class AeroBottomNav extends StatelessWidget {
  final int current;
  final Function(int) onChange;

  const AeroBottomNav({super.key, required this.current, required this.onChange});

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: AppPalette.surface,
          border: Border(top: BorderSide(color: AppPalette.outline)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                UiNavItem(
                  icon: Icons.music_note_rounded,
                  label: 'Пісні',
                  active: current == 0,
                  onTap: () => onChange(0),
                ),
                UiNavItem(
                  icon: Icons.download_rounded,
                  label: 'Завантажити',
                  active: current == 1,
                  onTap: () => onChange(1),
                ),
                UiNavItem(
                  icon: Icons.settings_rounded,
                  label: 'Налаштування',
                  active: current == 2,
                  onTap: () => onChange(2),
                ),
              ],
            ),
          ),
        ),
      );
}


// ================================================================
// SETTINGS SCREEN
// ================================================================

/// Рядок кружечків-пресетів кольору теми. Використовується і в
/// звичайних налаштуваннях (секція «Колір теми»), і в Debug-меню.
class _ThemeColorPicker extends StatelessWidget {
  final VoidCallback onChanged;

  const _ThemeColorPicker({required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: UiSpace.x4, vertical: UiSpace.x3),
      child: Wrap(
        spacing: UiSpace.x4,
        runSpacing: UiSpace.x3,
        children: AppTheme.presets.map((preset) {
          final selected = AppConfig.themeName == preset.id;
          return MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: () async {
                if (AppConfig.themeName == preset.id) return;
                await AppConfig.setThemeName(preset.id);
                onChanged();
              },
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                AnimatedContainer(
                  duration: UiDuration.fast,
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [preset.primary, preset.secondary],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    border: Border.all(
                      color: selected ? AppPalette.onSurface : AppPalette.outlineStrong,
                      width: selected ? 2.5 : 1.5,
                    ),
                  ),
                  child: selected
                      ? const Icon(Icons.check_rounded, color: Colors.white, size: 16)
                      : null,
                ),
                const SizedBox(height: UiSpace.x1),
                Text(
                  preset.label,
                  style: TextStyle(
                    fontSize: 10,
                    color: selected ? AppPalette.onSurface : AppPalette.textMuted,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ]),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class SettingsScreen extends StatefulWidget {
  final VoidCallback onEasterEgg;
  final List<Song> songs;
  final List<MusicPlaylist> playlists;
  final VoidCallback onDataChanged;
  final VoidCallback? onWallpaperChanged;
  const SettingsScreen({super.key, required this.onEasterEgg,
    required this.songs, required this.playlists, required this.onDataChanged,
    this.onWallpaperChanged});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _eggTaps = 0;
  int _versionTaps = 0;
  Timer? _versionTapTimer;

  void _onVersionTextTap() {
    _versionTaps++;
    _versionTapTimer?.cancel();
    _versionTapTimer = Timer(const Duration(milliseconds: 900), () => _versionTaps = 0);
    if (_versionTaps >= 5) {
      _versionTaps = 0;
      _versionTapTimer?.cancel();
      _showDebugMenu();
    }
  }

  void _showDebugMenu() {
    showUiSheet(
      context,
      title: 'Debug меню',
      child: StatefulBuilder(builder: (sheetContext, sheetSetState) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Приховані експериментальні перемикачі.', style: UiText.caption),
            const SizedBox(height: UiSpace.x5),

            Text('КОЛІР ТЕМИ', style: UiText.sectionLabel),
            const SizedBox(height: UiSpace.x3),
            _ThemeColorPicker(
              onChanged: () {
                sheetSetState(() {});
                setState(() {});
                widget.onWallpaperChanged?.call();
              },
            ),

            if (isMobilePlatform) ...[
              const SizedBox(height: UiSpace.x6),
              Text('ІНШЕ', style: UiText.sectionLabel),
              const SizedBox(height: UiSpace.x2),
              UiToggleTile(
                icon: Icons.desktop_windows_rounded,
                iconColor: AppPalette.accentSecondary,
                title: 'ПК режим',
                subtitle: 'Показати десктопний інтерфейс на телефоні',
                value: AppConfig.desktopLayout,
                onChanged: (v) async {
                  await AppConfig.setDesktopLayout(v);
                  sheetSetState(() {});
                  setState(() {});
                  widget.onWallpaperChanged?.call();
                }),
            ],
          ],
        );
      }),
    );
  }


  Future<void> _checkForUpdates() async {
    showDialog(context: context, barrierDismissible: false, builder: (_) => const Center(child: CircularProgressIndicator()));
    try {
      String currentPlatform() {
        if (Platform.isIOS) return 'ios';
        if (Platform.isAndroid) return 'android';
        if (Platform.isWindows) return 'windows';
        if (Platform.isMacOS) return 'macos';
        if (Platform.isLinux) return 'linux';
        return 'unknown';
      }

      int cmpVer(List<int> a, List<int> b) {
        final n = a.length > b.length ? a.length : b.length;
        for (var i = 0; i < n; i++) {
          final av = i < a.length ? a[i] : 0;
          final bv = i < b.length ? b[i] : 0;
          if (av != bv) return av.compareTo(bv);
        }
        return 0;
      }

      List<int> parseVersion(String s) {
        // Рахуємо лише версії з крапкою (6.0.0, 5.4, ...). Одиночне число
        // "420" із назви репозиторію pro420x1kmuxsk не має сприйматися
        // як версія 420 (через це старі релізи показувалися як оновлення).
        final matches = RegExp(r'(?:v)?(\d+(?:\.\d+){1,3})', caseSensitive: false)
            .allMatches(s);
        List<int> best = [0];
        for (final m in matches) {
          final v = m.group(1)!.split('.').map((p) => int.tryParse(p) ?? 0).toList();
          if (cmpVer(v, best) > 0) best = v;
        }
        return best;
      }

      bool matchesPlatform(Map<String, dynamic> r, String platform) {
        final text = '${r['name'] ?? ''}\n${r['tag_name'] ?? ''}\n${r['body'] ?? ''}'.toLowerCase();
        final p = platform.toLowerCase();
        final aliases = <String, List<String>>{
          'ios': ['ios', 'iphone', 'ipad'],
          'android': ['android'],
          'windows': ['windows', 'win'],
          'macos': ['macos', 'osx'],
          'linux': ['linux'],
        };
        final keys = aliases[p] ?? [p];
        return keys.any((k) => text.contains(k));
      }

      final platform = currentPlatform();
      final resp = await http.get(
        Uri.parse('https://api.github.com/repos/wwwfgged/pro420x1kmuxsk/releases?per_page=30'),
        headers: {'Accept': 'application/vnd.github+json'},
      ).timeout(const Duration(seconds: 20));
      if (mounted) Navigator.of(context).pop();
      if (resp.statusCode != 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Не вдалося перевірити оновлення (HTTP ${resp.statusCode})'),
          backgroundColor: Colors.red, behavior: SnackBarBehavior.floating));
        return;
      }

      final list = (jsonDecode(resp.body) as List<dynamic>).cast<Map<String, dynamic>>();
      const currentStr = '6.2.0';
      final currentVer = parseVersion(currentStr);

      Map<String, dynamic>? best;
      List<int>? bestVer;
      for (final r in list) {
        if (r['draft'] == true || r['prerelease'] == true) continue;
        if (!matchesPlatform(r, platform)) continue;
        final combined = '${r['name'] ?? ''} ${r['tag_name'] ?? ''}';
        final ver = parseVersion(combined);
        if (cmpVer(ver, currentVer) <= 0) continue;
        if (bestVer == null || cmpVer(ver, bestVer) > 0) {
          best = r;
          bestVer = ver;
        }
      }

      Future<void> openUrl(String url) async {
        try {
          await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
        } catch (_) {}
      }

      const releasesUrl = 'https://github.com/wwwfgged/pro420x1kmuxsk/releases';

      if (!mounted) return;
      if (best != null) {
        final tag = (best['tag_name'] ?? '').toString();
        final name = (best['name'] ?? tag).toString();
        final url = (best['html_url'] ?? releasesUrl).toString();
        showUiDialog(
          context,
          title: 'Доступне оновлення',
          message: 'Поточна версія: v$currentStr\nВерсія релізу: v${bestVer!.join('.')}\nПлатформа: ${platform.toUpperCase()}\nЗнайдено: ${name.isNotEmpty ? name : tag}',
          content: GestureDetector(
            onTap: () => openUrl(url),
            child: Text('Відкрити реліз →',
              style: TextStyle(color: AppPalette.accent, fontSize: 13,
                decoration: TextDecoration.underline)),
          ),
          actions: [
            UiButton(
              label: 'OK',
              variant: UiButtonVariant.primary,
              onPressed: () => Navigator.pop(context),
            ),
          ],
        );
      } else {
        showUiDialog(
          context,
          title: 'Оновлень немає',
          message: 'Для платформи ${platform.toUpperCase()} новіших релізів не знайдено (поточна v$currentStr).',
          content: GestureDetector(
            onTap: () => openUrl(releasesUrl),
            child: Text('Всі релізи на GitHub →',
              style: TextStyle(color: AppPalette.accent, fontSize: 13,
                decoration: TextDecoration.underline)),
          ),
          actions: [
            UiButton(
              label: 'OK',
              variant: UiButtonVariant.primary,
              onPressed: () => Navigator.pop(context),
            ),
          ],
        );
      }
    } catch (e) {
      if (mounted) Navigator.of(context, rootNavigator: true).maybePop();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Помилка перевірки: $e'),
        backgroundColor: Colors.red, behavior: SnackBarBehavior.floating));
    }
  }
  @override
  void dispose() {
    _versionTapTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasWallpaper = AppConfig.wallpaperBg && AppConfig.wallpaperPath != null;
    // Матовий фон шпалер тепер малюється ГЛОБАЛЬНО в main.dart (по всіх
    // вкладках), тож тут просто прозорий фон, якщо він увімкнутий, або
    // звичайний градієнт, якщо ні.
    return Container(
      decoration: hasWallpaper
        ? null
        : BoxDecoration(gradient: LinearGradient(
            colors: [AppPalette.bg0, AppPalette.bg1],
            begin: Alignment.topLeft, end: Alignment.bottomRight)),
      child: _settingsContent(context),
    );
  }

  Widget _settingsContent(BuildContext context) =>
    // Нижній SafeArea не потрібен — його вже враховує Scaffold через
    // bottomNavigationBar та bottomSheet із мініплеєром.
    SafeArea(bottom: false, child: ListView(padding: const EdgeInsets.all(UiSpace.x6), children: [
      UiPageHeader(
        title: 'Налаштування',
        actions: [
          GestureDetector(
            onTap: () { _eggTaps++; if (_eggTaps >= 7) { _eggTaps = 0; widget.onEasterEgg(); } },
            child: Icon(Icons.settings_rounded, color: AppPalette.textFaint, size: 20),
          ),
        ],
      ),
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _onVersionTextTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: UiSpace.x2),
          child: Text('${AppConfig.displayName} v6.2.0', style: UiText.caption),
        ),
      ),
      const SizedBox(height: UiSpace.x1),
      const UiNotice(
        icon: Icons.info_rounded,
        text: 'Налаштування зберігаються автоматично.',
      ),
      const SizedBox(height: UiSpace.x5),

      UiSection(title: 'Персоналізація', children: [
        UiSliderTile(
          icon: Icons.text_fields_rounded, iconColor: AppPalette.info,
          title: 'Розмір шрифту',
          valueLabel: '${(AppConfig.textScale * 100).round()}%',
          value: AppConfig.textScale, min: 0.85, max: 1.3, divisions: 9,
          onChanged: (v) async {
            await AppConfig.setTextScale(v);
            setState(() {});
            widget.onWallpaperChanged?.call();
          }),
        if (isMobilePlatform)
          UiTile(
            icon: Icons.smartphone_rounded, iconColor: AppPalette.warmAccent,
            title: 'Стиль мініплеєра',
            subtitle: switch (AppConfig.miniPlayerStyle) {
              'compact' => 'Компактний', 'large' => 'Великий', 'transparent' => 'Прозорий', _ => 'Звичайний'},
            trailing: Icon(Icons.chevron_right_rounded, color: AppPalette.textGhost),
            onTap: () async {
              const styles = ['compact', 'comfortable', 'large', 'transparent'];
              final idx = styles.indexOf(AppConfig.miniPlayerStyle);
              await AppConfig.setMiniPlayerStyle(styles[(idx + 1) % styles.length]);
              setState(() {});
              widget.onWallpaperChanged?.call();
            }),
        UiSliderTile(
          icon: Icons.view_list_rounded, iconColor: AppPalette.accentSecondary,
          title: 'Щільність списку пісень',
          valueLabel: AppConfig.listDensityScale <= 0.85 ? 'Компактно'
            : (AppConfig.listDensityScale >= 1.25 ? 'Великий' : 'Зручно'),
          value: AppConfig.listDensityScale, min: 0.75, max: 1.4, divisions: 13,
          onChanged: (v) async {
            await AppConfig.setListDensityScale(v);
            setState(() {});
            widget.onWallpaperChanged?.call();
          }),
      ]),
      const SizedBox(height: UiSpace.x4),

      // Колір теми тепер видно просто в параметрах, а не лише в
      // прихованому Debug-меню (5 тапів по версії). Це головний запит
      // користувача: «заміна кольору в параметрах».
      if (!isMobilePlatform) ...[
        UiSection(title: 'Колір теми', children: [
          _ThemeColorPicker(onChanged: () {
            setState(() {});
            widget.onWallpaperChanged?.call();
          }),
        ]),
        const SizedBox(height: UiSpace.x4),
      ],

      UiSection(title: 'Дизайн', children: [
        if (isMobilePlatform)
          UiTile(
            icon: Icons.image_rounded,
            iconColor: AppPalette.success,
            title: 'Зображення фону',
            subtitle: AppConfig.bgImagePath != null
              ? 'Вибрано з галереї'
              : 'Не вибрано — торкнись, щоб обрати',
            trailing: AppConfig.bgImagePath != null
              ? UiIconButton(
                  icon: Icons.close_rounded,
                  iconSize: 16,
                  color: AppPalette.textGhost,
                  onPressed: () async {
                    await AppConfig.setBgImagePath(null);
                    setState(() {});
                    widget.onWallpaperChanged?.call();
                  })
              : Icon(Icons.chevron_right_rounded, color: AppPalette.textGhost),
            onTap: () async {
              final picker = ImagePicker();
              final img = await picker.pickImage(source: ImageSource.gallery, imageQuality: 90);
              if (img != null) {
                await AppConfig.setBgImagePath(await persistPickedImage(img.path, 'bg_image'));
                setState(() {});
                widget.onWallpaperChanged?.call();
              }
            })
        else ...[
          UiToggleTile(
            icon: Icons.wallpaper_rounded,
            iconColor: AppPalette.success,
            title: 'Шпалери як фон',
            subtitle: 'Шпалери робочого столу за фоном плеєра',
            value: AppConfig.wallpaperBg,
            onChanged: (v) async {
              await AppConfig.setWallpaperBg(v);
              setState(() {});
              widget.onWallpaperChanged?.call();
            }),
          UiToggleTile(
            icon: Icons.brightness_6_rounded,
            iconColor: AppPalette.warmAccent,
            title: 'Світла тема',
            subtitle: 'Світлий вигляд плеєра та налаштувань',
            value: AppConfig.isLightMode,
            onChanged: (v) async {
              await AppConfig.setColorMode(v ? 'light' : 'dark');
              if (Platform.isWindows) WinTheme.setTitleBarDark(!v);
              setState(() {});
              widget.onWallpaperChanged?.call();
            }),
        ],
      ]),

      const SizedBox(height: UiSpace.x4),

      UiSection(title: 'Дані', children: [
        UiTile(
          icon: GoogleDriveService.isSignedIn ? Icons.cloud_done_rounded : Icons.cloud_outlined,
          iconColor: GoogleDriveService.isSignedIn ? AppPalette.success : AppPalette.accent,
          title: 'Бекап та відновлення',
          subtitle: GoogleDriveService.isSignedIn
            ? 'Підключено: ${GoogleDriveService.userEmail ?? ""}'
            : 'Google Drive — вхід, бекап, відновлення',
          trailing: Icon(Icons.chevron_right_rounded, color: AppPalette.textGhost),
          onTap: () async {
            await Navigator.push(context, MaterialPageRoute(
              builder: (_) => BackupScreen(
                songs: widget.songs, playlists: widget.playlists,
                onDataChanged: widget.onDataChanged)));
            if (mounted) setState(() {});
          },
        ),
      ]),

      if (AppConfig.testMode) ...[
        const SizedBox(height: UiSpace.x4),
        UiSection(title: 'Розробка (test mode)', children: [
          UiTile(icon: Icons.science_rounded, iconColor: AppPalette.warmAccent,
            title: 'Тестовий режим активний',
            subtitle: 'Запущено з ключем --test'),
        ]),
      ],

      const SizedBox(height: UiSpace.x4),

      UiSection(title: 'Про додаток', children: [
        UiTile(icon: Icons.info_outline_rounded, iconColor: AppPalette.success,
          title: 'Версія', subtitle: 'pro420x1kmuxsk v6.2.0 ($platformLabel)'),
        UiTile(icon: Icons.system_update_rounded, iconColor: AppPalette.accent,
          title: 'Оновлення',
          subtitle: 'Перевірити оновлення через GitHub',
          trailing: Icon(Icons.chevron_right_rounded, color: AppPalette.textGhost),
          onTap: _checkForUpdates),
        UiTile(icon: Icons.folder_rounded, iconColor: AppPalette.accentSecondary,
          title: 'Папка музики', subtitle: AppConfig.musicDirDisplay),
        UiTile(icon: Icons.save_rounded, iconColor: AppPalette.accent,
          title: 'Конфіг', subtitle: AppConfig.cfgPathDisplay),
        UiTile(icon: Icons.code_rounded, iconColor: AppPalette.accent,
          title: 'Фреймворк', subtitle: 'Flutter 3.41.9 • ${Platform.isWindows ? "Windows x64" : platformLabel}'),
      ]),
    ]));
}


