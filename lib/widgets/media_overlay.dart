import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import '../models/song.dart';
import '../theme/app_palette.dart';
import '../ui/ui.dart';

/// Компактний медіа-плеєр overlay (стиль Windows 11)
/// З'являється при наведенні мишки на нижній правий кут
/// або при натисканні на іконку плеєра

class MediaOverlay extends StatefulWidget {
  final Song? song;
  final bool isPlaying;
  final Duration position, duration;
  final VoidCallback onPlayPause, onNext, onPrev, onStop, onMinimize;
  final Function(Duration)? onSeek;

  const MediaOverlay({super.key,
    this.song, required this.isPlaying,
    required this.position, required this.duration,
    required this.onPlayPause, required this.onNext,
    required this.onPrev, required this.onStop,
    required this.onMinimize, this.onSeek});

  @override
  State<MediaOverlay> createState() => _MediaOverlayState();
}

class _MediaOverlayState extends State<MediaOverlay>
    with SingleTickerProviderStateMixin {
  bool _visible = false;
  bool _hovered = false;
  Timer? _hideTimer;
  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 250));
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.3), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));

    // Показуємо при зміні пісні
    if (widget.song != null) _show();
  }

  @override
  void didUpdateWidget(MediaOverlay old) {
    super.didUpdateWidget(old);
    if (widget.song != old.song && widget.song != null) {
      _show();
    }
  }

  void _show() {
    setState(() => _visible = true);
    _animCtrl.forward(from: 0);
    _resetTimer();
  }

  void _hide() {
    _animCtrl.reverse().then((_) {
      if (mounted && !_hovered) setState(() => _visible = false);
    });
  }

  void _resetTimer() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 4), () {
      if (!_hovered) _hide();
    });
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _animCtrl.dispose();
    super.dispose();
  }

  String _fmt(Duration d) =>
    '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  double get _progress => widget.duration.inMilliseconds > 0
    ? widget.position.inMilliseconds / widget.duration.inMilliseconds
    : 0.0;

  @override
  Widget build(BuildContext context) {
    if (widget.song == null) return const SizedBox.shrink();

    return Stack(children: [
      // Trigger zone — ТІЛЬКИ у правому нижньому куті (де з'являється картка),
      // а не на всю ширину. І hitTestBehavior: translucent, інакше MouseRegion
      // "з'їдає" кліки по AeroBottomNav навіть без власного обробника тапу —
      // саме через це не перемикались вкладки Налаштування/Завантаження,
      // коли грала музика.
      Positioned(
        bottom: 0, right: 0, width: 340,
        child: MouseRegion(
          hitTestBehavior: HitTestBehavior.translucent,
          onEnter: (_) { _show(); setState(() => _hovered = true); },
          onExit: (_) { setState(() => _hovered = false); _resetTimer(); },
          child: const SizedBox(height: 60))),

      // Media overlay card
      // Раніше був відступ 70px — картка висіла високо над нижньою
      // навігацією. Тепер вона майже торкається навігації (6px), як і
      // мініплеєр на мобільних.
      if (_visible)
        Positioned(
          bottom: 6, right: 16,
          left: null, top: null,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width - 32,
            ),
            child: MouseRegion(
            onEnter: (_) {
              setState(() => _hovered = true);
              _hideTimer?.cancel();
            },
            onExit: (_) {
              setState(() => _hovered = false);
              _resetTimer();
            },
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: _MediaCard(
                  song: widget.song!,
                  isPlaying: widget.isPlaying,
                  position: widget.position,
                  duration: widget.duration,
                  progress: _progress,
                  fmt: _fmt,
                  onPlayPause: widget.onPlayPause,
                  onNext: widget.onNext,
                  onPrev: widget.onPrev,
                  onStop: widget.onStop,
                  onMinimize: widget.onMinimize,
                  onSeek: (v) {
                    if (widget.onSeek != null && widget.duration.inMilliseconds > 0) {
                      final ms = (v.clamp(0.0, 1.0) * widget.duration.inMilliseconds).round();
                      widget.onSeek!(Duration(milliseconds: ms));
                    }
                  },
                ))))))
    ]);
  }
}

class _MediaCard extends StatelessWidget {
  final Song song;
  final bool isPlaying;
  final Duration position, duration;
  final double progress;
  final String Function(Duration) fmt;
  final VoidCallback onPlayPause, onNext, onPrev, onStop, onMinimize;
  final Function(double) onSeek;

  const _MediaCard({
    required this.song, required this.isPlaying,
    required this.position, required this.duration,
    required this.progress, required this.fmt,
    required this.onPlayPause, required this.onNext,
    required this.onPrev, required this.onStop,
    required this.onMinimize, required this.onSeek});

  @override
  Widget build(BuildContext context) {
    return UiSurface(
      width: 300,
      tone: UiTone.overlay,
      radius: UiRadius.lg,
      shadow: true,
      padding: EdgeInsets.zero,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        // Cover + info
        Padding(
          padding: const EdgeInsets.fromLTRB(UiSpace.x3, UiSpace.x3, UiSpace.x3, UiSpace.x2),
          child: Row(children: [
            // Cover
            ClipRRect(
              borderRadius: BorderRadius.circular(UiRadius.sm),
              child: song.coverPath != null
                ? Image.file(File(song.coverPath!),
                    width: 52, height: 52, fit: BoxFit.cover)
                : Container(width: 52, height: 52,
                    color: AppPalette.accentSoft,
                    child: Icon(Icons.music_note,
                      color: AppPalette.accent, size: 26))),
            const SizedBox(width: UiSpace.x3),

            // Title + time
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(song.title,
                style: TextStyle(
                  color: AppPalette.onSurface, fontSize: 14,
                  fontWeight: FontWeight.w600),
                maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 2),
              Text(song.artist,
                style: TextStyle(
                  color: AppPalette.textMuted, fontSize: 11),
                maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
              Text('${fmt(position)} / ${fmt(duration)}',
                style: TextStyle(
                  color: AppPalette.textFaint, fontSize: 10)),
            ])),

            // Close
            UiIconButton(
              icon: Icons.close_rounded,
              iconSize: 16,
              color: AppPalette.textFaint,
              onPressed: onStop,
            ),
          ])),

        // Progress bar (клікабельний + перетягуваний для перемотки)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: UiSpace.x3),
          child: LayoutBuilder(
            builder: (context, constraints) {
              void handleSeek(double dx) {
                final fraction = (dx / constraints.maxWidth).clamp(0.0, 1.0);
                onSeek(fraction);
              }
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (details) => handleSeek(details.localPosition.dx),
                onHorizontalDragUpdate: (details) => handleSeek(details.localPosition.dx),
                child: Padding(
                  // Невелика вертикальна "подушка" — легше поцілити пальцем/мишкою
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: UiProgressBar(
                    value: progress.clamp(0.0, 1.0).toDouble(),
                    height: 3,
                  ),
                ),
              );
            },
          ),
        ),

        // Controls
        Padding(
          padding: const EdgeInsets.fromLTRB(UiSpace.x3, 0, UiSpace.x3, UiSpace.x3),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Minimize
              UiIconButton(
                icon: Icons.remove_rounded,
                onPressed: onMinimize,
                iconSize: 18,
                color: AppPalette.textFaint,
              ),
              const Spacer(),

              // Prev
              UiIconButton(
                icon: Icons.skip_previous_rounded,
                onPressed: onPrev,
                iconSize: 22,
              ),

              const SizedBox(width: UiSpace.x2),

              // Play/Pause — головна кнопка
              UiPlayButton(
                isPlaying: isPlaying,
                onPressed: onPlayPause,
                size: 42,
              ),

              const SizedBox(width: UiSpace.x2),

              // Next
              UiIconButton(
                icon: Icons.skip_next_rounded,
                onPressed: onNext,
                iconSize: 22,
              ),

              const Spacer(),

              // Empty space for symmetry
              const SizedBox(width: 34),
            ])),
      ]));
  }
}


