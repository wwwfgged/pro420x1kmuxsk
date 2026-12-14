import 'package:flutter/material.dart';
import '../theme/app_palette.dart';
import 'ui_buttons.dart';
import 'ui_controls.dart';
import 'ui_surface.dart';
import 'ui_tokens.dart';

/// Секція налаштувань/контенту: підпис + одна легка поверхня.
class UiSection extends StatelessWidget {
  final String? title;
  final String? subtitle;
  final List<Widget> children;
  final EdgeInsetsGeometry? padding;
  final bool divided;
  final bool shadow;

  const UiSection({
    super.key,
    this.title,
    this.subtitle,
    required this.children,
    this.padding = const EdgeInsets.symmetric(vertical: UiSpace.x1),
    this.divided = true,
    this.shadow = false,
  });

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.only(left: 2, bottom: UiSpace.x2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title!.toUpperCase(), style: UiText.sectionLabel),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!, style: UiText.tiny),
                  ],
                ],
              ),
            ),
          UiSurface(
            padding: padding,
            shadow: shadow,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (divided && i > 0) const UiRowDivider(),
                  children[i],
                ],
              ],
            ),
          ),
        ],
      );
}

/// Універсальний рядок: іконка + заголовок + підпис + trailing.
class UiTile extends StatelessWidget {
  final IconData? icon;
  final Color? iconColor;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool dense;
  final bool destructive;

  const UiTile({
    super.key,
    this.icon,
    this.iconColor,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.dense = false,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final accent = destructive ? AppPalette.danger : (iconColor ?? AppPalette.accent);
    final row = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: UiSpace.x4,
        vertical: dense ? UiSpace.x2 : UiSpace.x3,
      ),
      child: Row(
        children: [
          if (icon != null) ...[
            UiIconBadge(icon: icon!, color: accent),
            const SizedBox(width: UiSpace.x3),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: destructive ? AppPalette.danger : AppPalette.onSurface,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 1),
                  Text(
                    subtitle!,
                    style: UiText.caption,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: UiSpace.x2),
            trailing!,
          ],
        ],
      ),
    );

    if (!enabled) {
      return Opacity(opacity: 0.55, child: row);
    }
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        hoverColor: AppPalette.surfaceHover,
        child: row,
      ),
    );
  }
}

class UiToggleTile extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  const UiToggleTile({
    super.key,
    required this.icon,
    this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) => UiTile(
        icon: icon,
        iconColor: iconColor,
        title: title,
        subtitle: subtitle,
        trailing: UiSwitch(value: value, onChanged: onChanged),
        onTap: onChanged == null ? null : () => onChanged!(!value),
      );
}

class UiSliderTile extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;
  final String title;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double>? onChanged;

  const UiSliderTile({
    super.key,
    required this.icon,
    this.iconColor,
    required this.title,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final accent = iconColor ?? AppPalette.accent;
    return Padding(
      padding: const EdgeInsets.fromLTRB(UiSpace.x4, UiSpace.x2, UiSpace.x4, UiSpace.x1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              UiIconBadge(icon: icon, color: accent),
              const SizedBox(width: UiSpace.x3),
              Expanded(child: Text(title, style: UiText.title)),
              Text(
                valueLabel,
                style: TextStyle(color: accent, fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          UiSlider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
            color: accent,
          ),
        ],
      ),
    );
  }
}

class UiEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const UiEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            UiSurface(
              padding: const EdgeInsets.all(UiSpace.x5),
              tone: UiTone.raised,
              radius: UiRadius.xl,
              child: Icon(icon, size: 40, color: AppPalette.accent.withOpacity(0.65)),
            ),
            const SizedBox(height: UiSpace.x4),
            Text(title, style: UiText.sectionTitle),
            const SizedBox(height: UiSpace.x1),
            Text(subtitle, style: UiText.caption),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: UiSpace.x3),
              UiButton(
                label: actionLabel,
                variant: UiButtonVariant.ghost,
                onPressed: onAction,
                foreground: AppPalette.accent,
              ),
            ],
          ],
        ),
      );
}

/// Заголовок екрана з необов'язковими діями.
class UiPageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget> actions;

  const UiPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (leading != null) ...[
            leading!,
            const SizedBox(width: UiSpace.x2),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: UiText.pageTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!, style: UiText.caption),
                ],
              ],
            ),
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(width: UiSpace.x3),
            Row(mainAxisSize: MainAxisSize.min, children: actions),
          ],
        ],
      );
}
