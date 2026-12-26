import 'package:flutter/material.dart';

import 'accessibility_tokens.dart';

class AccessTripTheme {
  static const Color _seedTeal = Color(0xFF0B6E69);

  static ThemeData buildLight({required bool highContrast}) {
    final scheme = highContrast
        ? const ColorScheme.highContrastLight(
            primary: Color(0xFF004743),
            onPrimary: Colors.white,
            secondary: Color(0xFF003B66),
            onSecondary: Colors.white,
            surface: Colors.white,
            onSurface: Colors.black,
            error: Color(0xFF8A0014),
            onError: Colors.white,
            outline: Colors.black,
          )
        : ColorScheme.fromSeed(
            seedColor: _seedTeal,
            brightness: Brightness.light,
            surface: const Color(0xFFF6F8F8),
          );
    return _baseTheme(scheme, highContrast: highContrast);
  }

  static ThemeData buildDark({required bool highContrast}) {
    final scheme = highContrast
        ? const ColorScheme.highContrastDark(
            primary: Color(0xFF6EF0E6),
            onPrimary: Colors.black,
            secondary: Color(0xFF8CD5FF),
            onSecondary: Colors.black,
            surface: Color(0xFF000000),
            onSurface: Colors.white,
            error: Color(0xFFFF8F9B),
            onError: Colors.black,
            outline: Colors.white,
          )
        : ColorScheme.fromSeed(
            seedColor: _seedTeal,
            brightness: Brightness.dark,
          );
    return _baseTheme(scheme, highContrast: highContrast);
  }

  static ThemeData _baseTheme(
    ColorScheme scheme, {
    required bool highContrast,
  }) {
    final borderWidth = highContrast ? 2.0 : 1.0;
    final outlineColor =
        highContrast ? scheme.onSurface : scheme.outlineVariant;

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.brightness == Brightness.dark
            ? (highContrast ? const Color(0xFF101010) : scheme.surfaceContainer)
            : (highContrast ? Colors.white : Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AccessibilityTokens.cardRadius),
          side: BorderSide(color: outlineColor, width: borderWidth),
        ),
        margin: EdgeInsets.zero,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(
            AccessibilityTokens.minTouchTarget,
            AccessibilityTokens.minLargeButtonHeight,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(
            AccessibilityTokens.minTouchTarget,
            AccessibilityTokens.minLargeButtonHeight,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(
            AccessibilityTokens.minTouchTarget,
            AccessibilityTokens.minTouchTarget,
          ),
          side: BorderSide(color: scheme.primary, width: borderWidth),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(
            AccessibilityTokens.minTouchTarget,
            AccessibilityTokens.minTouchTarget,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.brightness == Brightness.dark
            ? scheme.surfaceContainerHigh
            : Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: outlineColor, width: borderWidth),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: outlineColor, width: borderWidth),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.primary, width: 2.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      chipTheme: ChipThemeData(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        side: BorderSide(color: outlineColor, width: borderWidth),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 74,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        indicatorColor: scheme.primaryContainer,
      ),
    );
  }
}
