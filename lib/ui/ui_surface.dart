import 'package:flutter/material.dart';
import '../theme/app_palette.dart';
import 'ui_tokens.dart';

/// ================================================================
/// UI SURFACE
/// ================================================================
/// Легка заміна старому `AeroGlass`: щільна поверхня, тонка межа,
/// максимум одна стримана тінь. Без градієнтів, відблисків і
/// BackdropFilter — тому дешевше малюється й простіше перевикористовується.

enum UiTone { base, raised, sunken, overlay, accent, info, success, warning, danger }

class UiSurface extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final UiTone tone;
  final double? radius;
  final BorderRadius? borderRadius;
  final bool border;
  final bool shadow;
  final Color? color;
  final double? width;
  final double? height;
  final BoxConstraints? constraints;
  final Clip clipBehavior;

  const UiSurface({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.tone = UiTone.base,
    this.radius,
    this.borderRadius,
    this.border = true,
    this.shadow = false,
    this.color,
    this.width,
    this.height,
    this.constraints,
    this.clipBehavior = Clip.none,
  });

  Color get _background => switch (tone) {
        UiTone.base => AppPalette.surface,
        UiTone.raised => AppPalette.surfaceRaised,
        UiTone.sunken => AppPalette.surfaceSunken,
        UiTone.overlay => AppPalette.surfaceOverlay,
        UiTone.accent => AppPalette.accentSoft,
        UiTone.info => AppPalette.info.withOpacity(AppPalette.light ? 0.08 : 0.13),
        UiTone.success => AppPalette.success.withOpacity(AppPalette.light ? 0.08 : 0.13),
        UiTone.warning => AppPalette.warnBg,
        UiTone.danger => AppPalette.danger.withOpacity(AppPalette.light ? 0.08 : 0.13),
      };

  Color get _borderColor => switch (tone) {
        UiTone.accent => AppPalette.accentBorder,
        UiTone.info => AppPalette.info.withOpacity(0.22),
        UiTone.success => AppPalette.success.withOpacity(0.22),
        UiTone.warning => AppPalette.warnBorder,
        UiTone.danger => AppPalette.danger.withOpacity(0.26),
        _ => AppPalette.outline,
      };

  @override
  Widget build(BuildContext context) {
    final r = borderRadius ?? BorderRadius.circular(radius ?? UiRadius.lg);
    return Container(
      width: width,
      height: height,
      constraints: constraints,
      margin: margin,
      padding: padding,
      clipBehavior: clipBehavior,
      decoration: BoxDecoration(
        color: color ?? _background,
        borderRadius: r,
        border: border ? Border.all(color: _borderColor) : null,
        boxShadow: shadow
            ? [
                BoxShadow(
                  color: AppPalette.shadowSoft,
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ]
            : null,
      ),
      child: child,
    );
  }
}

/// М'яка підкладка під іконку — замінює старі glow-контейнери.
class UiIconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final double iconSize;
  final double? radius;

  const UiIconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 34,
    this.iconSize = 18,
    this.radius,
  });

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color.withOpacity(AppPalette.light ? 0.1 : 0.14),
          borderRadius: BorderRadius.circular(radius ?? UiRadius.sm),
        ),
        child: Icon(icon, color: color, size: iconSize),
      );
}

class UiDivider extends StatelessWidget {
  final double indent;
  final double endIndent;
  final double height;

  const UiDivider({super.key, this.indent = 0, this.endIndent = 0, this.height = 1});

  @override
  Widget build(BuildContext context) => Container(
        height: height,
        margin: EdgeInsets.only(left: indent, right: endIndent),
        color: AppPalette.outline,
      );
}

class UiProgressBar extends StatelessWidget {
  final double? value;
  final double height;
  final Color? color;
  final Color? background;

  const UiProgressBar({
    super.key,
    this.value,
    this.height = 4,
    this.color,
    this.background,
  });

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: LinearProgressIndicator(
          value: value,
          minHeight: height,
          backgroundColor: background ?? AppPalette.surfaceSunken,
          valueColor: AlwaysStoppedAnimation(color ?? AppPalette.accent),
        ),
      );
}
