import 'dart:ffi';
import 'package:ffi/ffi.dart';

/// Windows 11 (і 10 build 19041+) слідує системній світлій/темній темі для
/// РАМКИ вікна (title bar), незалежно від того, який UI малює сам
/// Flutter всередині. Раніше рамка примусово робилась темною — тепер вона
/// відповідає вибраній темі застосунку (темна/світла).
class WinTheme {
  static const _dwmwaUseImmersiveDarkMode = 20;

  /// Останній застосований стан і HWND, щоб не смикати DWM без потреби,
  /// але й не «залипати» на чужому вікні (на старті фокус може бути не наш).
  static int? _appliedHwnd;
  static bool? _appliedDark;

  /// Змусити рамку бути темною (старий виклик, лишений для сумісності).
  static void forceDarkTitleBar() => setTitleBarDark(true);

  /// Застосувати темну (true) або світлу (false) рамку вікна.
  /// Безпечно викликати повторно — стан кешується.
  static void setTitleBarDark(bool dark) {
    try {
      final user32 = DynamicLibrary.open('user32.dll');
      final dwmapi = DynamicLibrary.open('dwmapi.dll');

      final getForegroundWindow = user32
          .lookupFunction<IntPtr Function(), int Function()>('GetForegroundWindow');
      final findWindow = user32.lookupFunction<
          IntPtr Function(Pointer<Utf16>, Pointer<Utf16>),
          int Function(Pointer<Utf16>, Pointer<Utf16>)>('FindWindowW');

      final dwmSetWindowAttribute = dwmapi.lookupFunction<
          Int32 Function(IntPtr hwnd, Uint32 attr, Pointer<Int32> value, Uint32 size),
          int Function(int hwnd, int attr, Pointer<Int32> value, int size)>('DwmSetWindowAttribute');

      final sendMessage = user32.lookupFunction<
          IntPtr Function(IntPtr hwnd, Uint32 msg, IntPtr wParam, IntPtr lParam),
          int Function(int hwnd, int msg, int wParam, int lParam)>('SendMessageW');

      // Шукаємо саме своє вікно за класом/заголовком: на старті фокус може
      // бути в терміналі або іншому вікні, і DWM застосувався б не туди.
      final cls = 'FLUTTER_RUNNER_WIN32_WINDOW'.toNativeUtf16();
      final title = 'muzik420_new'.toNativeUtf16();
      var hwnd = findWindow(cls, title);
      calloc.free(cls);
      calloc.free(title);
      if (hwnd == 0) hwnd = getForegroundWindow();
      if (hwnd == 0) {
        print('[WinTheme] hwnd не знайдено, пропускаю');
        return;
      }
      if (_appliedHwnd == hwnd && _appliedDark == dark) return;

      final value = calloc<Int32>()..value = dark ? 1 : 0;
      try {
        final hr = dwmSetWindowAttribute(
            hwnd, _dwmwaUseImmersiveDarkMode, value, sizeOf<Int32>());
        // 0 = S_OK. Ненульовий код на старих Windows просто ігноруємо.
        if (hr == 0) {
          _appliedHwnd = hwnd;
          _appliedDark = dark;
          // DWM міняє колір рамки «ліниво»: без перемальовування
          // неклієнтної частини вона лишається старою до мінімізації.
          // WM_NCACTIVATE (0x0086) змушує рамку перемалюватись одразу,
          // без видимого блимання вікна.
          sendMessage(hwnd, 0x0086, 0, 0);
          sendMessage(hwnd, 0x0086, 1, 0);
        }
        print('[WinTheme] Рамка вікна: ${dark ? "темна" : "світла"} '
            '(hwnd=$hwnd, hr=$hr)');
      } finally {
        calloc.free(value);
      }
    } catch (e) {
      print('[WinTheme] Не вдалось застосувати рамку вікна: $e');
    }
  }
}
