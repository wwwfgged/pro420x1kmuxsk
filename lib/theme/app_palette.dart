import 'package:flutter/material.dart';
import '../config/app_config.dart';
import 'app_theme.dart';

/// Семантична палітра інтерфейсу.
///
/// Зберігає старий Aero-glass вигляд у темному режимі (за замовчуванням)
/// і дає світлий варіант тих самих поверхонь, коли увімкнено
/// `AppConfig.isLightMode`. Використовується ПК-інтерфейсом, плеєром-overlay
/// та глобальними діалогами. Мобільний UI не чіпає.
class AppPalette {
  const AppPalette._();

  static bool get light => AppConfig.isLightMode;

  // ===== Фони =====

  /// Три кольори фонового градієнта головної області.
  /// Світлі значення — темніший сірий, а не Clean White: білі панелі
  /// різали очі й погано поєднувались з фоном-шпалерами.
  static Color get bg0 => light ? const Color(0xFFD8DBE3) : const Color(0xFF14141E);
  static Color get bg1 => light ? const Color(0xFFCFD3DC) : const Color(0xFF181522);
  static Color get bg2 => light ? const Color(0xFFDEE1E8) : const Color(0xFF12121C);

  /// Сайдбар (з шпалерами / без).
  static Color get sidebar0 => light ? const Color(0xF2D8DBE3) : const Color(0xDD191924);
  static Color get sidebar1 => light ? const Color(0xE6CBCFD8) : const Color(0xBB14141E);
  static Color get sidebarWall0 => light ? const Color(0xE6D8DBE3) : const Color(0xCC191924);
  static Color get sidebarWall1 => light ? const Color(0xD9CBCFD8) : const Color(0xAA14141E);

  /// Верхня смуга заголовка.
  static Color get headerTop => light ? const Color(0x12000000) : const Color(0x22181822);

  /// Нижня навігація.
  static Color get nav0 => light ? const Color(0xF2D8DBE3) : const Color(0xDD181822);
  static Color get nav1 => light ? const Color(0xE6CBCFD8) : const Color(0xDD13131D);
  static Color get navWall0 => light ? const Color(0xE6D8DBE3) : const Color(0xAA181822);
  static Color get navWall1 => light ? const Color(0xD9CBCFD8) : const Color(0x8813131D);

  /// Глобальний фон Scaffold.
  static Color get scaffold => light ? const Color(0xFFD8DBE3) : const Color(0xFF12121A);

  // ===== Панелі =====

  /// Напівпрозора «скляна» поверхня AeroGlass.
  static Color get glass => light ? const Color(0x99D8DBE3) : const Color(0x991C1C28);

  /// Більш щільні панелі (плеєр-бар, картка overlay).
  static Color get panel => light ? const Color(0xF2DEE1E8) : const Color(0xCC1C1C28);
  static Color get panelAlt => light ? const Color(0xE8D3D7E0) : const Color(0xCC171721);
  static Color get card => light ? const Color(0xF2DEE1E8) : const Color(0xEE1C1C28);
  static Color get cardAlt => light ? const Color(0xE8D3D7E0) : const Color(0xEE171721);

  /// Верхній відблиск AeroGlass.
  static Color get sheen0 => light ? const Color(0x08000000) : const Color(0x33FFFFFF);
  static Color get sheen1 => light ? const Color(0x00000000) : const Color(0x05FFFFFF);

  /// Тонка межа панелей.
  static Color get border => light ? const Color(0x33808CA8) : const Color(0x337C5CFC);

  /// Розділювачі.
  static Color get divider => light ? const Color(0x22000000) : const Color(0x2E3A3A50);

  /// Hover-підсвітка рядків/кнопок.
  static Color get hover => light ? const Color(0x12000000) : const Color(0x22FFFFFF);

  /// Порожній стан / код-блок.
  static Color get inset => light ? const Color(0x0A000000) : const Color(0x110A0A0A);

  /// Поле введення в діалогах.
  static Color get fieldFill => light ? const Color(0xFFE4E7EE) : const Color(0xFF242432);
  static Color get fieldBorder => light ? const Color(0x44000000) : const Color(0xFF38384E);

  /// Фон діалогів і bottom-sheet.
  static Color get dialog => light ? const Color(0xFFDEE1E8) : const Color(0xFF1B1B25);
  static Color get sheet => light ? const Color(0xFFDEE1E8) : const Color(0xFF1D1D29);

  /// Фон прогрес-бару.
  static Color get track => light ? const Color(0x1A000000) : const Color(0x0DFFFFFF);

  /// Тінь панелей (у світлому режимі значно легша).
  static Color get shadow => light ? const Color(0x14000000) : const Color(0x4D000000);

  // ===== Текст =====

  /// Основний текст. Використовується замість `Colors.white` там, де
  /// це текст на нейтральній поверхні (не на акцентній кнопці).
  static Color get onSurface => light ? const Color(0xFF1C1C24) : Colors.white;
  static Color get text => onSurface;
  static Color get textSecondary => light ? const Color(0xCC2C2C38) : const Color(0xAAFFFFFF);
  static Color get textDim => textSecondary;
  static Color get textMuted => light ? const Color(0xCC3A3A48) : const Color(0x99757596);
  static Color get textFaint => light ? const Color(0xCC4A4A58) : const Color(0x887F7FA2);
  static Color get textGhost => light ? const Color(0xAA4A4A58) : const Color(0xFF7C7C9E);
  static Color get textSubtle => light ? const Color(0xCC4A4A58) : const Color(0xFF9A9AB8);
  static Color get textOnDarkDialog => light ? const Color(0xFF2C2C38) : const Color(0xFFCCCCDD);

  // ===== Фон-шпалери =====

  /// Матовий шар поверх шпалер. Раніше завжди був чорним на 55% із розмиттям
  /// 18 — через це фон виглядав похмурим, а у світлій темі все ставало сірим.
  /// Тепер у темній темі він легший, а у світлій — світлий.
  static Color get wallpaperScrim =>
      light ? const Color(0x9CE8EBF2) : const Color(0x6B000000);
  static double get wallpaperBlur => 10;

  /// Акцентний колір із обраної теми (не залежить від світло/темно).
  static Color get accent => AppTheme.primary;
  static Color get accentSecondary => AppTheme.secondary;

  /// Неактивні іконки/елементи (наприклад, недоступні пункти бекапу).
  static Color get disabled => light ? const Color(0x993A3A48) : const Color(0xFF50506A);

  /// Інформаційний (синій) акцент — у світлій темі темніший для контрасту.
  static Color get info => light ? const Color(0xFF1565C0) : const Color(0xFF2196F3);

  /// Успіх/підключено (зелені іконки). У світлій темі темніший зелений,
  /// щоб не «плавати» на світло-сірому.
  static Color get success => light ? const Color(0xFF2E7D32) : const Color(0xFF4CAF50);

  /// Теплий/помаранчевий акцент (бейдж TEST MODE, іконки експериментів).
  /// У темному режимі лишається старий `Colors.orange`.
  static Color get warmAccent => light ? const Color(0xFFB26A1A) : const Color(0xFFFF9800);

  /// Теплий блок попередження (вкладка «Завантажити»).
  static Color get warnBg => light ? const Color(0xFFFFF1DE) : const Color(0xFF2A1A1A);
  static Color get warnBorder => light ? const Color(0xFFFFD6A6) : const Color(0xFF5C3A3A);
  static Color get warnIcon => light ? const Color(0xFFB26A1A) : const Color(0xFFFC8C5C);
  static Color get warnText => light ? const Color(0xFF7A4A12) : const Color(0xFFE8C8B8);

  /// Світіння акценту (для старого Aero-glass, у світлому режимі м'якше).
  static Color get glow => light
      ? AppTheme.primary.withOpacity(0.18)
      : AppTheme.primary.withOpacity(0.33);

  // ===== Легкий модульний Ui-шар =====
  //
  // Ці токени — основа нового `lib/ui/`. Замість напівпрозорого скла,
  // градієнтів і важких тіней тут щільні поверхні, тонкі межі й один
  // стриманий shadow. Старі токени вище лишаються для мобільного UI.

  static Color get surface => light ? const Color(0xFFEDF0F5) : const Color(0xFF1B1B27);
  static Color get surfaceRaised => light ? const Color(0xFFF7F8FB) : const Color(0xFF242430);
  static Color get surfaceSunken => light ? const Color(0xFFE2E5EB) : const Color(0xFF17171F);
  static Color get surfaceOverlay => light ? const Color(0xFFF9FAFC) : const Color(0xFF2A2A37);

  static Color get surfaceHover => light ? const Color(0x0F1C1C24) : const Color(0x14FFFFFF);
  static Color get surfaceActive => accent.withOpacity(light ? 0.12 : 0.18);

  static Color get outline => light ? const Color(0x1A1C1C24) : const Color(0x24FFFFFF);
  static Color get outlineStrong => light ? const Color(0x331C1C24) : const Color(0x38FFFFFF);
  static Color get shadowSoft => light ? const Color(0x0F000000) : const Color(0x33000000);

  /// Неактивний (off) стан перемикача. Раніше трек був майже чорним і
  /// зливався з фоном, через що вимкнений перемикач майже не читався.
  static Color get switchTrackOff => light ? const Color(0xFFCDD2DE) : const Color(0xFF2E2E3E);
  static Color get switchTrackOffBorder => light ? const Color(0xFFB6BCCB) : const Color(0xFF44445C);
  static Color get switchThumbOff => light ? const Color(0xFFFFFFFF) : const Color(0xFFA9A9C2);

  static Color get accentSoft => accent.withOpacity(light ? 0.12 : 0.18);
  static Color get accentBorder => accent.withOpacity(light ? 0.28 : 0.38);

  /// Акцент, затемнений у світлій темі — щоб білий текст на кнопці
  /// лишався читабельним.
  static Color get accentStrong =>
      light ? Color.alphaBlend(Colors.black.withOpacity(0.18), accent) : accent;

  static Color get onAccent => Colors.white;
  static Color get danger => light ? const Color(0xFFC62828) : const Color(0xFFEF5350);

  /// Матовий шар поверх шпалер — без BackdropFilter (дешевше для GPU).
  static Color get wallpaperScrimTop =>
      light ? const Color(0xD9EEF1F5) : const Color(0x99000000);
  static Color get wallpaperScrimBottom =>
      light ? const Color(0xD9D8DBE3) : const Color(0xAA000000);
}
