import 'dart:io';
import 'package:flutter/material.dart';
import '../theme/app_palette.dart';
import 'package:image_picker/image_picker.dart';
import '../config/app_config.dart';
import '../platform_utils.dart';
import '../google_drive_service.dart';
import '../ui/ui.dart';

/// Wizard першого запуску: вітання → де зберігається музика →
/// Google Drive (опційно) → дизайн (шпалери/фон, платформозалежно) →
/// готово. Показується один раз, доки AppConfig.firstLaunchDone == false.
class OnboardingScreen extends StatefulWidget {
  final VoidCallback onDone;
  const OnboardingScreen({super.key, required this.onDone});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  int _page = 0;
  bool _signingIn = false;

  static const _total = 4;

  void _next() {
    if (_page < _total - 1) {
      _pageController.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    } else {
      _finish();
    }
  }

  Future<void> _finish() async {
    await AppConfig.markFirstLaunchDone();
    AppConfig.dismissForceOnboarding();
    widget.onDone();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    body: UiPageBackground(child: SafeArea(child: Column(children: [
      const SizedBox(height: UiSpace.x3),
      // Індикатор кроків
      Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(_total, (i) =>
        AnimatedContainer(duration: UiDuration.slow,
          margin: const EdgeInsets.symmetric(horizontal: UiSpace.x1),
          width: i == _page ? 22 : 8, height: 8,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            color: i <= _page ? AppPalette.accent : AppPalette.surfaceSunken)))),
      Expanded(child: PageView(
        controller: _pageController,
        physics: const NeverScrollableScrollPhysics(),
        onPageChanged: (i) => setState(() => _page = i),
        children: [
          _WelcomeStep(onNext: _next),
          _MusicFolderStep(onNext: _next),
          _GoogleDriveStep(onNext: _next, signingIn: _signingIn,
            onSignIn: () async {
              setState(() => _signingIn = true);
              await GoogleDriveService.signIn();
              if (mounted) setState(() => _signingIn = false);
            }),
          _DesignStep(onFinish: _finish),
        ])),
    ]))),
  );
}

class _StepScaffold extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Widget? extra;
  final String buttonLabel;
  final VoidCallback onNext;
  final Widget? secondaryAction;

  const _StepScaffold({required this.icon, required this.iconColor, required this.title,
    required this.subtitle, this.extra, required this.buttonLabel, required this.onNext,
    this.secondaryAction});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: UiSpace.x8),
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Container(width: 96, height: 96,
        decoration: BoxDecoration(shape: BoxShape.circle,
          color: iconColor.withOpacity(AppPalette.light ? 0.12 : 0.16),
          border: Border.all(color: iconColor.withOpacity(0.35))),
        child: Icon(icon, size: 44, color: iconColor)),
      const SizedBox(height: UiSpace.x6),
      Text(title, textAlign: TextAlign.center,
        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppPalette.onSurface)),
      const SizedBox(height: UiSpace.x3),
      Text(subtitle, textAlign: TextAlign.center,
        style: TextStyle(fontSize: 14, color: AppPalette.textSecondary, height: 1.4)),
      if (extra != null) ...[const SizedBox(height: UiSpace.x5), extra!],
      const SizedBox(height: UiSpace.x8),
      UiButton(
        label: buttonLabel,
        variant: UiButtonVariant.primary,
        expand: true,
        height: 52,
        onPressed: onNext,
      ),
      if (secondaryAction != null) ...[const SizedBox(height: UiSpace.x2), secondaryAction!],
      const SizedBox(height: UiSpace.x6),
    ]));
}

class _WelcomeStep extends StatelessWidget {
  final VoidCallback onNext;
  const _WelcomeStep({required this.onNext});
  @override
  Widget build(BuildContext context) => _StepScaffold(
    icon: Icons.music_note_rounded, iconColor: AppPalette.accent,
    title: 'Вітаємо в pro420x1kmuxsk',
    subtitle: 'Твій особистий музичний плеєр — з завантаженням із YouTube/TikTok, '
      'плейлистами й резервним копіюванням у Google Drive.\n\nНалаштуємо кілька речей за хвилину.',
    buttonLabel: 'Почати', onNext: onNext);
}

class _MusicFolderStep extends StatelessWidget {
  final VoidCallback onNext;
  const _MusicFolderStep({required this.onNext});
  @override
  Widget build(BuildContext context) => _StepScaffold(
    icon: Icons.folder_rounded, iconColor: AppPalette.success,
    title: 'Де зберігається музика',
    subtitle: 'Всі завантажені пісні й обкладинки автоматично зберігаються тут:',
    extra: UiSurface(
      tone: UiTone.raised,
      padding: const EdgeInsets.symmetric(horizontal: UiSpace.x4, vertical: UiSpace.x3),
      child: Text(AppConfig.musicDirDisplay, textAlign: TextAlign.center,
        style: TextStyle(fontSize: 12, color: AppPalette.accent, fontFamily: 'monospace')),
    ),
    buttonLabel: 'Далі', onNext: onNext);
}

class _GoogleDriveStep extends StatelessWidget {
  final VoidCallback onNext;
  final VoidCallback onSignIn;
  final bool signingIn;
  const _GoogleDriveStep({required this.onNext, required this.onSignIn, required this.signingIn});
  @override
  Widget build(BuildContext context) => _StepScaffold(
    icon: Icons.cloud_rounded, iconColor: AppPalette.info,
    title: 'Резервне копіювання',
    subtitle: GoogleDriveService.isSignedIn
      ? 'Вхід виконано: ${GoogleDriveService.userEmail ?? ""}\nТвої плейлисти можна зберігати в Google Drive.'
      : 'Увійди через Google, щоб мати змогу зберігати й відновлювати плейлисти з Google Drive. '
        'Можна зробити це й пізніше в Налаштуваннях.',
    buttonLabel: GoogleDriveService.isSignedIn ? 'Далі' : 'Пропустити',
    onNext: onNext,
    secondaryAction: GoogleDriveService.isSignedIn ? null : UiButton(
      label: signingIn ? 'Вхід...' : 'Увійти через Google',
      icon: Icons.login_rounded,
      variant: UiButtonVariant.ghost,
      foreground: AppPalette.info,
      onPressed: signingIn ? null : onSignIn,
    ));
}

class _DesignStep extends StatefulWidget {
  final VoidCallback onFinish;
  const _DesignStep({required this.onFinish});
  @override
  State<_DesignStep> createState() => _DesignStepState();
}

class _DesignStepState extends State<_DesignStep> {
  @override
  Widget build(BuildContext context) => _StepScaffold(
    icon: Icons.palette_rounded, iconColor: AppPalette.accentSecondary,
    title: 'Готово!',
    subtitle: Platform.isWindows
      ? 'Можеш увімкнути шпалери робочого столу як фон плеєра прямо зараз — або будь-коли пізніше в Налаштуваннях.'
      : 'Можеш вибрати зображення з галереї як фон плеєра прямо зараз — або будь-коли пізніше в Налаштуваннях.',
    extra: Platform.isWindows
      ? _WallpaperToggleInline(onChanged: () => setState(() {}))
      : _BgImagePickerInline(onChanged: () => setState(() {})),
    buttonLabel: 'Почати користуватись', onNext: widget.onFinish);
}

class _WallpaperToggleInline extends StatelessWidget {
  final VoidCallback onChanged;
  const _WallpaperToggleInline({required this.onChanged});
  @override
  Widget build(BuildContext context) => UiSurface(
    tone: UiTone.raised,
    padding: const EdgeInsets.symmetric(horizontal: UiSpace.x4, vertical: UiSpace.x1),
    child: Row(children: [
      Expanded(child: Text('Шпалери як фон', style: TextStyle(fontSize: 13, color: AppPalette.onSurface))),
      UiSwitch(value: AppConfig.wallpaperBg,
        onChanged: (v) async { await AppConfig.setWallpaperBg(v); onChanged(); }),
    ]));
}

class _BgImagePickerInline extends StatelessWidget {
  final VoidCallback onChanged;
  const _BgImagePickerInline({required this.onChanged});
  @override
  Widget build(BuildContext context) => UiSurface(
    tone: UiTone.raised,
    padding: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    child: UiTile(
      icon: Icons.image_rounded,
      iconColor: AppPalette.success,
      title: AppConfig.bgImagePath != null ? 'Зображення вибрано ✓' : 'Обрати зображення з галереї',
      onTap: () async {
        final img = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 90);
        if (img != null) { await AppConfig.setBgImagePath(await persistPickedImage(img.path, 'bg_image')); onChanged(); }
      },
    ));
}
