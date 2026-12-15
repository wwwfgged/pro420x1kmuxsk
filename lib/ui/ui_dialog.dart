import 'package:flutter/material.dart';
import '../theme/app_palette.dart';
import 'ui_buttons.dart';
import 'ui_controls.dart';
import 'ui_surface.dart';
import 'ui_tokens.dart';

/// Уніфікований діалог нового Ui-шару.
///
/// Замість стандартного AlertDialog з різними фоном/відступами по файлах —
/// одна поверхня, один заголовок і один рядок дій.
Future<T?> showUiDialog<T>(
  BuildContext context, {
  required String title,
  String? message,
  Widget? content,
  List<Widget> actions = const [],
  bool barrierDismissible = true,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: (_) => Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: UiSpace.x5, vertical: UiSpace.x6),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: UiSurface(
          tone: UiTone.overlay,
          radius: UiRadius.xl,
          shadow: true,
          padding: const EdgeInsets.all(UiSpace.x5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: UiText.sectionTitle),
              if (message != null) ...[
                const SizedBox(height: UiSpace.x2),
                Text(message, style: TextStyle(color: AppPalette.textSecondary, fontSize: 13, height: 1.45)),
              ],
              if (content != null) ...[
                const SizedBox(height: UiSpace.x4),
                content,
              ],
              const SizedBox(height: UiSpace.x5),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  for (var i = 0; i < actions.length; i++) ...[
                    if (i > 0) const SizedBox(width: UiSpace.x2),
                    actions[i],
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<bool?> showUiConfirm(
  BuildContext context, {
  required String title,
  String? message,
  String confirmLabel = 'OK',
  String cancelLabel = 'Скасувати',
  bool destructive = false,
}) {
  return showUiDialog<bool>(
    context,
    title: title,
    message: message,
    actions: [
      UiButton(
        label: cancelLabel,
        variant: UiButtonVariant.ghost,
        onPressed: () => Navigator.of(context).pop(false),
      ),
      UiButton(
        label: confirmLabel,
        variant: destructive ? UiButtonVariant.danger : UiButtonVariant.primary,
        onPressed: () => Navigator.of(context).pop(true),
      ),
    ],
  );
}

Future<String?> showUiPrompt(
  BuildContext context, {
  required String title,
  required TextEditingController controller,
  String hint = '',
  String confirmLabel = 'OK',
}) {
  return showUiDialog<String>(
    context,
    title: title,
    content: UiTextField(
      controller: controller,
      hint: hint,
      autofocus: true,
      onSubmitted: (v) => Navigator.of(context).pop(v.trim()),
    ),
    actions: [
      UiButton(
        label: 'Скасувати',
        variant: UiButtonVariant.ghost,
        onPressed: () => Navigator.of(context).pop(),
      ),
      UiButton(
        label: confirmLabel,
        variant: UiButtonVariant.primary,
        onPressed: () => Navigator.of(context).pop(controller.text.trim()),
      ),
    ],
  );
}

/// Легкий bottom-sheet: та сама поверхня, але із заокругленими верхніми кутами.
class UiSheet extends StatelessWidget {
  final Widget child;
  final String? title;
  final EdgeInsetsGeometry padding;

  const UiSheet({
    super.key,
    required this.child,
    this.title,
    this.padding = const EdgeInsets.fromLTRB(UiSpace.x4, UiSpace.x2, UiSpace.x4, UiSpace.x4),
  });

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.86),
        child: UiSurface(
          tone: UiTone.overlay,
          borderRadius: BorderRadius.vertical(top: Radius.circular(UiRadius.xl)),
          shadow: true,
          padding: padding,
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 34,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: UiSpace.x3),
                  decoration: BoxDecoration(
                    color: AppPalette.outlineStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                if (title != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: UiSpace.x2),
                    child: Text(title!, style: UiText.sectionTitle),
                  ),
                Flexible(
                  child: SingleChildScrollView(
                    child: child,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

Future<T?> showUiSheet<T>(
  BuildContext context, {
  required Widget child,
  String? title,
}) {
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => UiSheet(title: title, child: child),
  );
}
