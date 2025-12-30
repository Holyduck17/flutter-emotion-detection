import 'package:flutter/material.dart';

/// Modern, comprehensive color palette for Heartfelt app
/// Uses a cohesive design system with primary, secondary, and semantic colors
class AppColors {
  // Primary Brand Colors - Modern Purple/Indigo Gradient
  static const Color primary = Color(0xFF6366F1); // Modern Indigo
  static const Color primaryLight = Color(0xFF818CF8); // Light Indigo
  static const Color primaryDark = Color(0xFF4F46E5); // Dark Indigo

  // Secondary Colors - Coral/Warm accent
  static const Color secondary = Color(0xFFF97316); // Warm Coral
  static const Color secondaryLight = Color(0xFFFDA34B); // Light Coral
  static const Color secondaryDark = Color(0xFFEA580C); // Dark Coral

  // Accent Colors for Emotions
  static const Color emotionHappy = Color(0xFFFACC15); // Yellow/Gold
  static const Color emotionSad = Color(0xFF3B82F6); // Blue
  static const Color emotionAngry = Color(0xFFDC2626); // Red
  static const Color emotionNeutral = Color(0xFF6B7280); // Gray
  static const Color emotionSurprise = Color(0xFFA78BFA); // Purple
  static const Color emotionFear = Color(0xFF22D3EE); // Cyan
  static const Color emotionDisgust = Color(0xFF84CC16); // Lime

  // Neutral Colors
  static const Color background = Color(0xFFF8FAFC); // Soft white/gray
  static const Color surface = Colors.white;
  static const Color surfaceDim = Color(0xFFF1F5F9); // Light gray surface
  
  // Text Colors
  static const Color textPrimary = Color(0xFF1E293B); // Dark slate
  static const Color textSecondary = Color(0xFF64748B); // Slate gray
  static const Color textTertiary = Color(0xFF94A3B8); // Light slate

  // Semantic Colors
  static const Color success = Color(0xFF10B981); // Green
  static const Color warning = Color(0xFFF59E0B); // Amber
  static const Color error = Color(0xFFEF4444); // Red
  static const Color info = Color(0xFF0EA5E9); // Sky Blue

  // Border & Divider
  static const Color border = Color(0xFFE2E8F0); // Light gray
  static const Color divider = Color(0xFFCBD5E1); // Medium gray

  // Shadows
  static const Color shadowLight = Color(0x0A000000);
  static const Color shadowMedium = Color(0x14000000);
  static const Color shadowDark = Color(0x1F000000);

  // Brand core colors initialized (for backward compatibility)
  static Color brandPrimary = primary;
  static Color brandSecondary = secondary;

  // Allow theme controller to update these at runtime
  static void setBrand({required Color primary, required Color secondary}) {
    brandPrimary = primary;
    brandSecondary = secondary;
  }

  // Modern app gradient (vertical)
  static Gradient get appGradient => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [primary, primaryLight],
      );

  // Secondary gradient
  static Gradient get secondaryGradient => const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [secondary, secondaryLight],
      );

  // Sheet background with rounded top corners and subtle gradient
  static const BorderRadius sheetRadius = BorderRadius.only(
    topLeft: Radius.circular(32),
    topRight: Radius.circular(32),
  );

  static BoxDecoration get sheetDecoration => const BoxDecoration(
        color: surface,
        borderRadius: sheetRadius,
        boxShadow: [
          BoxShadow(
            color: shadowDark,
            blurRadius: 20,
            offset: Offset(0, -8),
          )
        ],
      );

  // Modern card with elevated shadow and rounded corners
  static BoxDecoration cardDecoration({double borderRadius = 16}) => BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: shadowMedium,
            blurRadius: 12,
            offset: const Offset(0, 4),
          )
        ],
      );

  // Gradient card for premium sections
  static BoxDecoration gradientCardDecoration({double borderRadius = 16}) => BoxDecoration(
        gradient: appGradient,
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: primary.withOpacity(0.2),
            blurRadius: 16,
            offset: const Offset(0, 4),
          )
        ],
      );

  // Subtle border decoration
  static BoxDecoration borderDecoration({
    double borderRadius = 12,
    Color borderColor = border,
    double borderWidth = 1.5,
  }) =>
      BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: borderColor, width: borderWidth),
      );

  // Get emotion color by name
  static Color getEmotionColor(String emotion) {
    switch (emotion.toLowerCase()) {
      case 'happy':
        return emotionHappy;
      case 'sad':
        return emotionSad;
      case 'angry':
        return emotionAngry;
      case 'neutral':
        return emotionNeutral;
      case 'surprise':
        return emotionSurprise;
      case 'fear':
        return emotionFear;
      case 'disgust':
        return emotionDisgust;
      default:
        return primary;
    }
  }

  // Map of emotion colors (for convenience)
  static const Map<String, Color> emotionColors = {
    'happy': emotionHappy,
    'sad': emotionSad,
    'angry': emotionAngry,
    'neutral': emotionNeutral,
    'surprise': emotionSurprise,
    'fear': emotionFear,
    'disgust': emotionDisgust,
  };
}
