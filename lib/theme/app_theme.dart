import 'package:flutter/material.dart';

final ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.light);

extension ThemeColors on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  // Backgrounds
  Color get bgPrimary => isDark ? const Color(0xFF101828) : Colors.white;
  Color get bgSecondary => isDark ? const Color(0xFF1D2939) : const Color(0xFFF9FAFB);
  Color get bgTertiary => isDark ? const Color(0xFF344054) : const Color(0xFFF2F4F7);
  
  // Borders
  Color get borderPrimary => isDark ? const Color(0xFF344054) : const Color(0xFFEAECF0);
  Color get borderSecondary => isDark ? const Color(0xFF475467) : const Color(0xFFD0D5DD);
  
  // Text
  Color get textPrimary => isDark ? const Color(0xFFF9FAFB) : const Color(0xFF101828);
  Color get textSecondary => isDark ? const Color(0xFFEAECF0) : const Color(0xFF344054);
  Color get textBody => isDark ? const Color(0xFFD0D5DD) : const Color(0xFF475467);
  Color get textMuted => isDark ? const Color(0xFF98A2B3) : const Color(0xFF667085);
  
  // Accents
  Color get accentPrimary => isDark ? const Color(0xFF9E77ED) : const Color(0xFF7F56D9);
  Color get accentRed => isDark ? const Color(0xFFF04438) : const Color(0xFFD92D20);
}

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      brightness: Brightness.light,
      primaryColor: const Color(0xFF7F56D9),
      scaffoldBackgroundColor: const Color(0xFFF9FAFB),
      fontFamily: 'Inter',
      useMaterial3: true,
      colorScheme: const ColorScheme.light(
        primary: Color(0xFF7F56D9),
        surface: Colors.white,
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      primaryColor: const Color(0xFF9E77ED),
      scaffoldBackgroundColor: const Color(0xFF101828),
      fontFamily: 'Inter',
      useMaterial3: true,
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF9E77ED),
        surface: Color(0xFF1D2939),
      ),
    );
  }
}
