import 'package:flutter/material.dart';
import '../theme/app_palette.dart';
import 'ui_surface.dart';
import 'ui_tokens.dart';

enum UiButtonVariant { primary, secondary, ghost, danger }

/// Легка кнопка зі станами hover/pressed, але без градієнтів і glow.
class UiButton extends StatelessWidget {
  final String? label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final UiButtonVariant variant;
  final bool expand;
  final bool compact;
  final double? height;
  final Color? foreground;

  const UiButton({
    super.key,
    this.label,
    this.icon,
    this.onPressed,
    this.variant = UiButtonVariant.secondary,
    this.expand = false,
    this.compact = false,
    this.height,
    this.foreground,
  });

  bool get _enabled => onPressed != null;

  Color get _background => switch (variant) {
        UiButtonVariant.primary => AppPalette.accentStrong,
        UiButtonVariant.secondary => AppPalette.surfaceRaised,
        UiButtonVariant.ghost => Colors.transparent,
        UiButtonVariant.danger => AppPalette.danger,
      };

  Color get _border => switch (variant) {
        UiButtonVariant.primary => Colors.transparent,
        UiButtonVariant.secondary => AppPalette.outlineStrong,
        UiButtonVariant.ghost => Colors.transparent,
        UiButtonVariant.danger => Colors.transparent,
      };

  Color get _foreground {
    if (foreground != null) return foreground!;
    return switch (variant) {
      UiButtonVariant.primary || UiButtonVariant.danger => AppPalette.onAccent,
      UiButtonVariant.secondary => AppPalette.onSurface,
      UiButtonVariant.ghost => AppPalette.textSecondary,
    };
  }

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(compact ? UiRadius.sm : UiRadius.md);
    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: compact ? 15 : 17, color: _foreground),
          if (label != null) const SizedBox(width: UiSpace.x2),
        ],
        if (label != null)
          Flexible(
            child: Text(
              label!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: _foreground,
                fontSize: compact ? 12 : 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );

    final button = MouseRegion(
      cursor: _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: Opacity(
        opacity: _enabled ? 1 : 0.45,
        child: Material(
          color: _background,
          shape: RoundedRectangleBorder(
            borderRadius: r,
            side: BorderSide(color: _border),
          ),
          child: InkWell(
            onTap: onPressed,
            borderRadius: r,
            hoverColor: variant == UiButtonVariant.primary || variant == UiButtonVariant.danger
                ? Colors.white.withOpacity(0.08)
                : AppPalette.surfaceHover,
            child: Container(
              height: height ?? (compact ? UiSizes.buttonCompact : UiSizes.button),
              padding: EdgeInsets.symmetric(horizontal: compact ? UiSpace.x3 : UiSpace.x4),
              alignment: Alignment.center,
              child: content,
            ),
          ),
        ),
      ),
    );

    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// Компактна іконкова кнопка з hover-підкладкою.
class UiIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final double iconSize;
  final Color? color;
  final bool active;

  const UiIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.tooltip,
    this.iconSize = 18,
    this.color,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final button = MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: Material(
        color: active ? AppPalette.accentSoft : Colors.transparent,
        borderRadius: BorderRadius.circular(UiRadius.sm),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(UiRadius.sm),
          hoverColor: AppPalette.surfaceHover,
          child: SizedBox(
            width: UiSizes.iconButton + 6,
            height: UiSizes.iconButton + 6,
            child: Icon(
              icon,
              size: iconSize,
              color: enabled
                  ? (color ?? (active ? AppPalette.accent : AppPalette.textSecondary))
                  : AppPalette.disabled,
            ),
          ),
        ),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}

/// Кругла кнопка відтворення — головний акцент плеєра.
class UiPlayButton extends StatelessWidget {
  final bool isPlaying;
  final VoidCallback? onPressed;
  final double size;

  const UiPlayButton({
    super.key,
    required this.isPlaying,
    this.onPressed,
    this.size = 38,
  });

  @override
  Widget build(BuildContext context) => MouseRegion(
        cursor: onPressed == null ? SystemMouseCursors.basic : SystemMouseCursors.click,
        child: Material(
          color: AppPalette.accentStrong,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onPressed,
            customBorder: const CircleBorder(),
            hoverColor: Colors.white.withOpacity(0.1),
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(
                isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                color: AppPalette.onAccent,
                size: size * 0.52,
              ),
            ),
          ),
        ),
      );
}

/// Невеликий службовий бейдж (версія, TEST MODE, статус).
class UiChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color? color;
  final bool outlined;

  const UiChip({
    super.key,
    required this.label,
    this.icon,
    this.color,
    this.outlined = true,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppPalette.accent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: UiSpace.x2, vertical: 2),
      decoration: BoxDecoration(
        color: c.withOpacity(AppPalette.light ? 0.1 : 0.15),
        borderRadius: BorderRadius.circular(UiRadius.xs),
        border: outlined ? Border.all(color: c.withOpacity(0.28)) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: c),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: c,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

/// Інформаційна/попереджувальна смуга.
class UiNotice extends StatelessWidget {
  final IconData icon;
  final String text;
  final UiTone tone;

  const UiNotice({
    super.key,
    required this.icon,
    required this.text,
    this.tone = UiTone.info,
  });

  @override
  Widget build(BuildContext context) {
    final color = switch (tone) {
      UiTone.warning => AppPalette.warnIcon,
      UiTone.danger => AppPalette.danger,
      UiTone.success => AppPalette.success,
      _ => AppPalette.info,
    };
    final textColor = switch (tone) {
      UiTone.warning => AppPalette.warnText,
      UiTone.danger => AppPalette.danger,
      UiTone.success => AppPalette.success,
      _ => AppPalette.info,
    };
    return UiSurface(
      tone: tone,
      padding: const EdgeInsets.symmetric(horizontal: UiSpace.x3, vertical: UiSpace.x2),
      child: Row(
        children: [
          Icon(icon, color: color, size: 15),
          const SizedBox(width: UiSpace.x2),
          Expanded(
            child: Text(text, style: TextStyle(color: textColor, fontSize: 11, height: 1.35)),
          ),
        ],
      ),
    );
  }
}
