import 'dart:io';
import 'package:flutter/material.dart';
import '../models/song.dart';
import '../google_drive_service.dart';
import '../download_core.dart';
import '../config/app_config.dart';
import '../theme/app_palette.dart';
import '../ui/ui.dart';

/// Окремий екран "Бекап та відновлення" — усе, що стосується Google Drive:
/// вхід/вихід, створення бекапу, відновлення, видалення бекапу з Drive.
class BackupScreen extends StatefulWidget {
  final List<Song> songs;
  final List<MusicPlaylist> playlists;
  final VoidCallback onDataChanged;
  const BackupScreen({super.key, required this.songs, required this.playlists,
    required this.onDataChanged});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  bool _googleBusy = false;
  bool _opRunning = false;
  String _opStatus = '';
  double _opProgress = 0;
  bool _infoLoading = false;
  ({bool exists, int fileCount})? _backupInfo;

  @override
  void initState() {
    super.initState();
    if (GoogleDriveService.isSignedIn) _refreshBackupInfo();
  }

  Future<void> _refreshBackupInfo() async {
    setState(() => _infoLoading = true);
    final info = await GoogleDriveService.getBackupInfo();
    if (mounted) setState(() { _backupInfo = info; _infoLoading = false; });
  }

  Future<void> _handleGoogleConnect() async {
    if (GoogleDriveService.isSignedIn) {
      final ok = await showUiConfirm(
        context,
        title: 'Відключити Google акаунт?',
        confirmLabel: 'Відключити',
        destructive: true,
      );
      if (ok == true) {
        await GoogleDriveService.signOut();
        if (mounted) setState(() => _backupInfo = null);
      }
      return;
    }

    setState(() => _googleBusy = true);
    try {
      final ok = await GoogleDriveService.signIn();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(ok ? '✅ Google акаунт підключено: ${GoogleDriveService.userEmail ?? ""}'
                            : '❌ Не вдалось увійти'),
          backgroundColor: ok ? const Color(0xFF4CAF50) : Colors.red,
          behavior: SnackBarBehavior.floating));
      }
      if (ok) await _refreshBackupInfo();
    } finally {
      if (mounted) setState(() => _googleBusy = false);
    }
  }

  Future<void> _handleBackup() async {
    setState(() { _opRunning = true; _opStatus = 'Починаю бекап...'; _opProgress = 0; });
    try {
      final base = await getMusicDir();
      final sourcesFile = File('${base.path}/${SourceStore.fileNameOf()}');
      final sources = await SourceStore.readAll(sourcesFile);

      final ok = await GoogleDriveService.backup(
        songs: widget.songs,
        playlists: widget.playlists,
        sources: sources,
        onProgress: (status, progress) {
          if (mounted) setState(() { _opStatus = status; _opProgress = progress; });
        });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(ok ? '✅ Бекап завершено' : '❌ Бекап не вдався'),
          backgroundColor: ok ? const Color(0xFF4CAF50) : Colors.red,
          behavior: SnackBarBehavior.floating));
      }
      if (ok) await _refreshBackupInfo();
    } finally {
      if (mounted) setState(() => _opRunning = false);
    }
  }

  Future<void> _handleRestore() async {
    final confirm = await showUiConfirm(
      context,
      title: 'Відновити з бекапу?',
      message: 'Пісні з посиланням будуть перекачані заново, решта — завантажена з Drive. '
        'Це може зайняти багато часу залежно від розміру бібліотеки.',
      confirmLabel: 'Відновити',
    );
    if (confirm != true) return;

    setState(() { _opRunning = true; _opStatus = 'Починаю відновлення...'; _opProgress = 0; });
    try {
      final ok = await GoogleDriveService.restore(
        onProgress: (status, progress) {
          if (mounted) setState(() { _opStatus = status; _opProgress = progress; });
        });

      widget.onDataChanged();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(ok ? '✅ Відновлення завершено' : '❌ Відновлення не вдалось'),
          backgroundColor: ok ? const Color(0xFF4CAF50) : Colors.red,
          behavior: SnackBarBehavior.floating));
      }
    } finally {
      if (mounted) setState(() => _opRunning = false);
    }
  }

  Future<void> _handleDeleteBackup() async {
    final confirm = await showUiConfirm(
      context,
      title: 'Видалити бекап з Drive?',
      message: 'Буде видалено всю папку "muzik420_backup" разом з усіма файлами '
        '(${_backupInfo?.fileCount ?? "?"} шт.) на Google Drive. Локальні файли не постраждають. '
        'Дію неможливо скасувати.',
      confirmLabel: 'Видалити',
      destructive: true,
    );
    if (confirm != true) return;

    setState(() { _opRunning = true; _opStatus = 'Видаляю бекап...'; _opProgress = 0; });
    try {
      final ok = await GoogleDriveService.deleteBackup();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(ok ? '✅ Бекап видалено' : '❌ Не вдалось видалити'),
          backgroundColor: ok ? const Color(0xFF4CAF50) : Colors.red,
          behavior: SnackBarBehavior.floating));
      }
      if (ok) await _refreshBackupInfo();
    } finally {
      if (mounted) setState(() => _opRunning = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = GoogleDriveService.isSignedIn;
    final hasWallpaper = AppConfig.wallpaperBg && AppConfig.wallpaperPath != null;
    return UiPageBackground(
      wallpaperPath: hasWallpaper ? AppConfig.wallpaperPath : null,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(UiSpace.x4, UiSpace.x3, UiSpace.x4, UiSpace.x2),
              child: UiPageHeader(
                title: 'Бекап та відновлення',
                leading: UiIconButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: 'Назад',
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(UiSpace.x5, UiSpace.x2, UiSpace.x5, UiSpace.x5),
                children: [
                  UiSection(title: 'Google акаунт', children: [
                    UiTile(
                      icon: signedIn ? Icons.check_circle_rounded : Icons.account_circle_rounded,
                      iconColor: signedIn ? AppPalette.success : AppPalette.disabled,
                      title: signedIn ? (GoogleDriveService.userEmail ?? 'Підключено') : 'Не підключено',
                      subtitle: signedIn ? 'Натисни, щоб відключити' : 'Натисни, щоб підключити',
                      trailing: _googleBusy
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppPalette.accent,
                              ),
                            )
                          : null,
                      onTap: _googleBusy ? null : _handleGoogleConnect,
                    ),
                  ]),

                  const SizedBox(height: UiSpace.x5),

                  UiSection(title: 'Резервна копія', children: [
                    UiTile(
                      icon: Icons.cloud_upload_rounded,
                      iconColor: signedIn ? AppPalette.accent : AppPalette.disabled,
                      title: 'Зробити бекап',
                      subtitle: signedIn
                          ? '${widget.songs.length} пісень, ${widget.playlists.length} плейлістів'
                          : 'Спершу підключи акаунт',
                      onTap: (signedIn && !_opRunning) ? _handleBackup : null,
                    ),
                    UiTile(
                      icon: Icons.cloud_download_rounded,
                      iconColor: signedIn ? AppPalette.accentSecondary : AppPalette.disabled,
                      title: 'Відновити',
                      subtitle: signedIn ? 'Завантажити бекап з Drive' : 'Спершу підключи акаунт',
                      onTap: (signedIn && !_opRunning) ? _handleRestore : null,
                    ),
                    if (signedIn)
                      UiTile(
                        icon: Icons.delete_forever_rounded,
                        iconColor: (_backupInfo?.exists ?? false) ? AppPalette.danger : AppPalette.disabled,
                        title: 'Видалити бекап з Drive',
                        subtitle: _infoLoading
                            ? 'Перевіряю...'
                            : (_backupInfo?.exists ?? false)
                                ? '${_backupInfo!.fileCount} файлів на Drive'
                                : 'Бекапу ще немає',
                        onTap: (!_opRunning && (_backupInfo?.exists ?? false)) ? _handleDeleteBackup : null,
                      ),
                  ]),

                  if (_opRunning)
                    Padding(
                      padding: const EdgeInsets.only(top: UiSpace.x4),
                      child: UiSurface(
                        tone: UiTone.raised,
                        padding: const EdgeInsets.all(UiSpace.x4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _opStatus,
                              style: TextStyle(color: AppPalette.onSurface, fontSize: 13),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: UiSpace.x2),
                            UiProgressBar(
                              value: _opProgress > 0 ? _opProgress : null,
                              height: 4,
                            ),
                          ],
                        ),
                      ),
                    ),

                  const SizedBox(height: UiSpace.x5),
                  const UiNotice(
                    icon: Icons.info_outline_rounded,
                    text: 'Пісні, завантажені з YouTube/TikTok, зберігаються в бекапі як посилання '
                      '(не файлом) — це швидше й економить місце на Drive.',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
