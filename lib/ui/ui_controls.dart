import 'package:flutter/material.dart';
import '../theme/app_palette.dart';
import 'ui_surface.dart';
import 'ui_tokens.dart';

/// Компактний перемикач без градієнта — легший за стандартний Switch.
class UiSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;

  const UiSwitch({super.key, required this.value, this.onChanged});

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        onTap: enabled ? () => onChanged!(!value) : null,
        child: Opacity(
          opacity: enabled ? 1 : 0.5,
          child: AnimatedContainer(
            duration: UiDuration.normal,
            curve: Curves.easeOut,
            width: 40,
            height: 22,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: value ? AppPalette.accentStrong : AppPalette.switchTrackOff,
              borderRadius: BorderRadius.circular(UiRadius.pill),
              border: Border.all(
                color: value ? AppPalette.accentStrong : AppPalette.switchTrackOffBorder,
              ),
            ),
            child: AnimatedAlign(
              duration: UiDuration.normal,
              curve: Curves.easeOut,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: value ? AppPalette.onAccent : AppPalette.switchThumbOff,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: AppPalette.shadowSoft, blurRadius: 3, offset: const Offset(0, 1)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Уніфікований слайдер із тонким треком.
class UiSlider extends StatelessWidget {
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final ValueChanged<double>? onChanged;
  final Color? color;

  const UiSlider({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    this.divisions,
    this.onChanged,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppPalette.accent;
    return SliderTheme(
      data: SliderThemeData(
        trackHeight: 3,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 13),
        activeTrackColor: c,
        inactiveTrackColor: AppPalette.surfaceSunken,
        thumbColor: c,
        overlayColor: c.withOpacity(0.16),
        trackShape: const RoundedRectSliderTrackShape(),
      ),
      child: Slider(
        value: value,
        min: min,
        max: max,
        divisions: divisions,
        onChanged: onChanged,
      ),
    );
  }
}

/// Текстове поле в стилі нових поверхонь.
class UiTextField extends StatelessWidget {
  final TextEditingController? controller;
  final String? hint;
  final IconData? icon;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;
  final bool obscureText;
  final double height;
  final Widget? suffix;

  const UiTextField({
    super.key,
    this.controller,
    this.hint,
    this.icon,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    this.obscureText = false,
    this.height = UiSizes.field,
    this.suffix,
  });

  @override
  Widget build(BuildContext context) => Container(
        height: height,
        decoration: BoxDecoration(
          color: AppPalette.surfaceSunken,
          borderRadius: BorderRadius.circular(UiRadius.md),
          border: Border.all(color: AppPalette.outlineStrong),
        ),
        padding: EdgeInsets.only(
          left: icon == null ? UiSpace.x3 : 0,
          right: suffix == null ? UiSpace.x3 : 0,
        ),
        child: Row(
          children: [
            if (icon != null)
              SizedBox(
                width: 38,
                child: Icon(icon, color: AppPalette.textFaint, size: 16),
              ),
            Expanded(
              child: TextField(
                controller: controller,
                autofocus: autofocus,
                obscureText: obscureText,
                onChanged: onChanged,
                onSubmitted: onSubmitted,
                cursorColor: AppPalette.accent,
                style: TextStyle(color: AppPalette.onSurface, fontSize: 13, height: 1.2),
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  hintText: hint,
                  hintStyle: TextStyle(color: AppPalette.textFaint, fontSize: 13, height: 1.2),
                ),
              ),
            ),
            if (suffix != null) suffix!,
          ],
        ),
      );
}

class UiSearchField extends StatelessWidget {
  final TextEditingController? controller;
  final String hint;
  final ValueChanged<String>? onChanged;

  const UiSearchField({
    super.key,
    this.controller,
    this.hint = 'Пошук...',
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) => UiTextField(
        controller: controller,
        hint: hint,
        icon: Icons.search_rounded,
        onChanged: onChanged,
      );
}

/// Маленький горизонтальний розділювач для рядків налаштувань.
class UiRowDivider extends StatelessWidget {
  const UiRowDivider({super.key});

  @override
  Widget build(BuildContext context) => const UiDivider(
        indent: UiSpace.x4,
        endIndent: UiSpace.x4,
      );
}
