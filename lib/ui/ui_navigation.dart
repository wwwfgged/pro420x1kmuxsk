import 'package:flutter/material.dart';
import '../theme/app_palette.dart';
import 'ui_tokens.dart';

/// Пункт нижньої навігації ПК: легка підсвітка, без градієнта й тіні.
class UiNavItem extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const UiNavItem({
    super.key,
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  State<UiNavItem> createState() => _UiNavItemState();
}

class _UiNavItemState extends State<UiNavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.active;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: UiDuration.fast,
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 7),
          decoration: BoxDecoration(
            color: active
                ? AppPalette.accentSoft
                : (_hovered ? AppPalette.surfaceHover : Colors.transparent),
            borderRadius: BorderRadius.circular(UiRadius.md),
            border: active ? Border.all(color: AppPalette.accentBorder) : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                widget.icon,
                color: active ? AppPalette.accent : AppPalette.textGhost,
                size: 21,
              ),
              const SizedBox(height: 2),
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 10,
                  color: active ? AppPalette.accent : AppPalette.textGhost,
                  fontWeight: active ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
