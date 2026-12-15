import 'dart:io';
import 'package:flutter/material.dart';
import '../theme/app_palette.dart';

/// ================================================================
/// BACKGROUND LAYER
/// ================================================================
/// Матовий фон без BackdropFilter. Раніше шпалери розмивались `ImageFilter.blur`
/// на кожному кадрі — це найдорожша частина старого інтерфейсу. Тепер
/// використовується звичайне зображення + градієнтний scrim: виглядає
/// спокійніше й майже не навантажує GPU.

class UiWallpaperLayer extends StatelessWidget {
  final String path;

  const UiWallpaperLayer({super.key, required this.path});

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cacheWidth = (MediaQuery.sizeOf(context).width * dpr)
        .round()
        .clamp(640, 2560);
    return Stack(
        fit: StackFit.expand,
        children: [
          Image.file(
            File(path),
            fit: BoxFit.cover,
            filterQuality: FilterQuality.low,
            // Шпалери можуть бути 4K/8K. Декодуємо їх під розмір вікна,
            // інакше перший кадр і кожна зміна розміру «зависають» на
            // декодуванні десятків мегапікселів.
            cacheWidth: cacheWidth,
            gaplessPlayback: true,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppPalette.wallpaperScrimTop,
                  AppPalette.wallpaperScrimBottom,
                ],
              ),
            ),
          ),
        ],
      );
  }
}

/// Готовий фон сторінки: шпалери, якщо задані, інакше — стриманий градієнт.
class UiPageBackground extends StatelessWidget {
  final Widget child;
  final String? wallpaperPath;

  const UiPageBackground({
    super.key,
    required this.child,
    this.wallpaperPath,
  });

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          if (wallpaperPath != null)
            UiWallpaperLayer(path: wallpaperPath!)
          else
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppPalette.bg0, AppPalette.bg1, AppPalette.bg2],
                  stops: const [0, 0.55, 1],
                ),
              ),
            ),
          child,
        ],
      );
}
