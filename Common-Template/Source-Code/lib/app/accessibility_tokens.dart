import 'package:flutter/material.dart';

/// Shared accessibility tokens ensuring consistent touch targets,
/// spacing, and non-colour-only visual cues.
class AccessibilityTokens {
  static const double minTouchTarget = 48.0;
  static const double minLargeButtonHeight = 52.0;
  static const double cardRadius = 16.0;
  static const double badgeRadius = 10.0;
  static const double pagePadding = 16.0;
  static const double sectionSpacing = 20.0;
  static const double itemSpacing = 12.0;

  static Duration motionDuration(bool reducedMotion, [int ms = 220]) =>
      reducedMotion ? Duration.zero : Duration(milliseconds: ms);
}

enum BadgeTone { verified, reported, warning, danger, unknown, demo, neutral }

class TonePalette {
  const TonePalette({
    required this.background,
    required this.foreground,
    required this.border,
  });

  final Color background;
  final Color foreground;
  final Color border;

  static TonePalette resolve(
    BadgeTone tone, {
    required Brightness brightness,
    required bool highContrast,
  }) {
    final isDark = brightness == Brightness.dark;
    if (highContrast) {
      if (isDark) {
        return switch (tone) {
          BadgeTone.verified => const TonePalette(
              background: Color(0xFF002B19),
              foreground: Color(0xFF7BFFB5),
              border: Color(0xFF7BFFB5),
            ),
          BadgeTone.reported => const TonePalette(
              background: Color(0xFF00223B),
              foreground: Color(0xFF8CD5FF),
              border: Color(0xFF8CD5FF),
            ),
          BadgeTone.warning => const TonePalette(
              background: Color(0xFF332200),
              foreground: Color(0xFFFFE066),
              border: Color(0xFFFFE066),
            ),
          BadgeTone.danger => const TonePalette(
              background: Color(0xFF3A000A),
              foreground: Color(0xFFFF9AA2),
              border: Color(0xFFFF9AA2),
            ),
          BadgeTone.demo => const TonePalette(
              background: Color(0xFF2B103D),
              foreground: Color(0xFFE7B8FF),
              border: Color(0xFFE7B8FF),
            ),
          BadgeTone.unknown || BadgeTone.neutral => const TonePalette(
              background: Color(0xFF1F1F1F),
              foreground: Colors.white,
              border: Colors.white,
            ),
        };
      }
      return switch (tone) {
        BadgeTone.verified => const TonePalette(
            background: Color(0xFFE5FFF0),
            foreground: Color(0xFF004D25),
            border: Color(0xFF004D25),
          ),
        BadgeTone.reported => const TonePalette(
            background: Color(0xFFE3F4FF),
            foreground: Color(0xFF003B66),
            border: Color(0xFF003B66),
          ),
        BadgeTone.warning => const TonePalette(
            background: Color(0xFFFFF5CC),
            foreground: Color(0xFF5C3B00),
            border: Color(0xFF5C3B00),
          ),
        BadgeTone.danger => const TonePalette(
            background: Color(0xFFFFE5E8),
            foreground: Color(0xFF7A0014),
            border: Color(0xFF7A0014),
          ),
        BadgeTone.demo => const TonePalette(
            background: Color(0xFFF3E5FF),
            foreground: Color(0xFF4A0A70),
            border: Color(0xFF4A0A70),
          ),
        BadgeTone.unknown || BadgeTone.neutral => const TonePalette(
            background: Color(0xFFF0F0F0),
            foreground: Color(0xFF111111),
            border: Color(0xFF111111),
          ),
      };
    }

    if (isDark) {
      return switch (tone) {
        BadgeTone.verified => const TonePalette(
            background: Color(0xFF133326),
            foreground: Color(0xFF91E5B7),
            border: Color(0xFF3FA673),
          ),
        BadgeTone.reported => const TonePalette(
            background: Color(0xFF132D44),
            foreground: Color(0xFF96CCF7),
            border: Color(0xFF4D94CC),
          ),
        BadgeTone.warning => const TonePalette(
            background: Color(0xFF3B2B0F),
            foreground: Color(0xFFFFD67A),
            border: Color(0xFFD49A2A),
          ),
        BadgeTone.danger => const TonePalette(
            background: Color(0xFF3F181F),
            foreground: Color(0xFFFFA6AF),
            border: Color(0xFFE06472),
          ),
        BadgeTone.demo => const TonePalette(
            background: Color(0xFF2E1E3B),
            foreground: Color(0xFFDAB8F5),
            border: Color(0xFF9B6EC4),
          ),
        BadgeTone.unknown || BadgeTone.neutral => const TonePalette(
            background: Color(0xFF262A2E),
            foreground: Color(0xFFD9DEE3),
            border: Color(0xFF6B737A),
          ),
      };
    }

    return switch (tone) {
      BadgeTone.verified => const TonePalette(
          background: Color(0xFFE7F6ED),
          foreground: Color(0xFF0E5A36),
          border: Color(0xFF6DB890),
        ),
      BadgeTone.reported => const TonePalette(
          background: Color(0xFFE6F1FB),
          foreground: Color(0xFF0E4975),
          border: Color(0xFF6EA5D4),
        ),
      BadgeTone.warning => const TonePalette(
          background: Color(0xFFFFF4DB),
          foreground: Color(0xFF6E4700),
          border: Color(0xFFD9A336),
        ),
      BadgeTone.danger => const TonePalette(
          background: Color(0xFFFDEAEB),
          foreground: Color(0xFF8A1C28),
          border: Color(0xFFD67A83),
        ),
      BadgeTone.demo => const TonePalette(
          background: Color(0xFFF2E9FA),
          foreground: Color(0xFF56287C),
          border: Color(0xFFA980CC),
        ),
      BadgeTone.unknown || BadgeTone.neutral => const TonePalette(
          background: Color(0xFFEEF1F4),
          foreground: Color(0xFF2F3740),
          border: Color(0xFF9BA4AD),
        ),
    };
  }
}
