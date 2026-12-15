import 'dart:io';
import 'package:flutter/material.dart';
import '../models/song.dart';
import '../theme/app_palette.dart';
import '../ui/ui.dart';

class MiniPlayerWidget extends StatelessWidget {
  final Song? song;
  final bool isPlaying;
  final Duration position, duration;
  final VoidCallback onPlayPause, onNext, onPrev, onStop, onExpand;
  const MiniPlayerWidget({super.key, this.song, required this.isPlaying, required this.position,
    required this.duration, required this.onPlayPause, required this.onNext,
    required this.onPrev, required this.onStop, required this.onExpand});

  String _fmt(Duration d) => '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return UiSurface(
      width: 320,
      tone: UiTone.overlay,
      radius: UiRadius.lg,
      shadow: true,
      padding: const EdgeInsets.all(UiSpace.x3),
      child: Column(children: [
        Row(children: [
          _Cover(path: song?.coverPath, size: 48),
          const SizedBox(width: UiSpace.x3),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(song?.title ?? 'Немає пісні',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppPalette.onSurface),
              maxLines: 1, overflow: TextOverflow.ellipsis),
            Text('${_fmt(position)} / ${_fmt(duration)}', style: UiText.tiny),
          ])),
          UiIconButton(icon: Icons.close_rounded, iconSize: 18, onPressed: onStop),
          UiIconButton(icon: Icons.open_in_full_rounded, iconSize: 18, onPressed: onExpand),
        ]),
        const SizedBox(height: UiSpace.x1),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          UiIconButton(icon: Icons.skip_previous_rounded, onPressed: onPrev, iconSize: 22),
          const SizedBox(width: UiSpace.x2),
          UiPlayButton(isPlaying: isPlaying, onPressed: onPlayPause, size: 34),
          const SizedBox(width: UiSpace.x2),
          UiIconButton(icon: Icons.skip_next_rounded, onPressed: onNext, iconSize: 22),
        ]),
      ]),
    );
  }
}

class MiniPlayerBar extends StatelessWidget {
  final Song song;
  final bool isPlaying;
  final Duration position, duration;
  final VoidCallback onPlayPause, onNext, onPrev, onStop, onMinimize;
  const MiniPlayerBar({super.key, required this.song, required this.isPlaying, required this.position,
    required this.duration, required this.onPlayPause, required this.onNext,
    required this.onPrev, required this.onStop, required this.onMinimize});

  String _fmt(Duration d) => '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return UiSurface(
      margin: const EdgeInsets.symmetric(horizontal: UiSpace.x3, vertical: UiSpace.x2),
      padding: const EdgeInsets.symmetric(horizontal: UiSpace.x3, vertical: UiSpace.x2),
      tone: UiTone.overlay,
      radius: UiRadius.md,
      child: Row(children: [
        _Cover(path: song.coverPath, size: 40),
        const SizedBox(width: UiSpace.x3),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(song.title,
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppPalette.onSurface),
            maxLines: 1, overflow: TextOverflow.ellipsis),
          Text('${_fmt(position)} / ${_fmt(duration)}', style: UiText.tiny),
        ])),
        UiIconButton(icon: Icons.skip_previous_rounded, onPressed: onPrev, iconSize: 22),
        UiPlayButton(isPlaying: isPlaying, onPressed: onPlayPause, size: 32),
        UiIconButton(icon: Icons.skip_next_rounded, onPressed: onNext, iconSize: 22),
        UiIconButton(icon: Icons.close_rounded, onPressed: onStop, iconSize: 20),
        UiIconButton(icon: Icons.remove_rounded, onPressed: onMinimize, iconSize: 20),
      ]),
    );
  }
}

class _Cover extends StatelessWidget {
  final String? path;
  final double size;
  const _Cover({this.path, required this.size});

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(UiRadius.sm),
        child: path != null
            ? Image.file(File(path!), width: size, height: size, fit: BoxFit.cover)
            : Container(
                width: size,
                height: size,
                color: AppPalette.accentSoft,
                child: Icon(Icons.music_note, color: AppPalette.accent, size: size * 0.5),
              ),
      );
}
