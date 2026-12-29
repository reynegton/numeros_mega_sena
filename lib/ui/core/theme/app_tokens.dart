import 'package:material_ui/material_ui.dart';

/// Semantic spacing tokens used across the UI layer.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
}

/// Semantic border-radius tokens used across the UI layer.
abstract final class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 14;
  static const double xl = 16;
  static const double pill = 999;
}

/// Semantic color tokens registered as a [ThemeExtension] on [ThemeData].
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.canvas,
    required this.card,
    required this.subtleSurface,
    required this.border,
    required this.positive,
    required this.positiveContainer,
    required this.warning,
    required this.warningContainer,
    required this.manual,
    required this.manualContainer,
    required this.textMuted,
    required this.onPositiveContainer,
    required this.onWarningContainer,
    required this.onManualContainer,
  });

  final Color canvas;
  final Color card;
  final Color subtleSurface;
  final Color border;
  final Color positive;
  final Color positiveContainer;
  final Color warning;
  final Color warningContainer;
  final Color manual;
  final Color manualContainer;
  final Color textMuted;
  final Color onPositiveContainer;
  final Color onWarningContainer;
  final Color onManualContainer;

  static const AppColors light = AppColors(
    canvas: Color(0xFFF6F7F6),
    card: Color(0xFFFFFFFF),
    subtleSurface: Color(0xFFEFF2F0),
    border: Color(0xFFE2E7E4),
    positive: Color(0xFF007B4A),
    positiveContainer: Color(0xFFE6F4EE),
    warning: Color(0xFFB47B17),
    warningContainer: Color(0xFFFDF4E3),
    manual: Color(0xFF25638A),
    manualContainer: Color(0xFFEAF3F9),
    textMuted: Color(0xFF5B6661),
    onPositiveContainer: Color(0xFF064E31),
    onWarningContainer: Color(0xFF6E4809),
    onManualContainer: Color(0xFF153E59),
  );

  static const AppColors dark = AppColors(
    canvas: Color(0xFF0E1110),
    card: Color(0xFF151A18),
    subtleSurface: Color(0xFF1C2320),
    border: Color(0xFF27302C),
    positive: Color(0xFF34C785),
    positiveContainer: Color(0xFF132B21),
    warning: Color(0xFFE0A83B),
    warningContainer: Color(0xFF2B2212),
    manual: Color(0xFF64A8D6),
    manualContainer: Color(0xFF142633),
    textMuted: Color(0xFF95A39C),
    onPositiveContainer: Color(0xFFB7F2D4),
    onWarningContainer: Color(0xFFF8DFA8),
    onManualContainer: Color(0xFFCBE6F7),
  );

  /// Safely resolves [AppColors] from [context], falling back to [light] or
  /// [dark] according to [ThemeData.brightness] when isolated tests omit the
  /// extension.
  static AppColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<AppColors>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  @override
  AppColors copyWith({
    Color? canvas,
    Color? card,
    Color? subtleSurface,
    Color? border,
    Color? positive,
    Color? positiveContainer,
    Color? warning,
    Color? warningContainer,
    Color? manual,
    Color? manualContainer,
    Color? textMuted,
    Color? onPositiveContainer,
    Color? onWarningContainer,
    Color? onManualContainer,
  }) {
    return AppColors(
      canvas: canvas ?? this.canvas,
      card: card ?? this.card,
      subtleSurface: subtleSurface ?? this.subtleSurface,
      border: border ?? this.border,
      positive: positive ?? this.positive,
      positiveContainer: positiveContainer ?? this.positiveContainer,
      warning: warning ?? this.warning,
      warningContainer: warningContainer ?? this.warningContainer,
      manual: manual ?? this.manual,
      manualContainer: manualContainer ?? this.manualContainer,
      textMuted: textMuted ?? this.textMuted,
      onPositiveContainer: onPositiveContainer ?? this.onPositiveContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
      onManualContainer: onManualContainer ?? this.onManualContainer,
    );
  }

  @override
  AppColors lerp(covariant ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) {
      return this;
    }
    return AppColors(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      card: Color.lerp(card, other.card, t)!,
      subtleSurface: Color.lerp(subtleSurface, other.subtleSurface, t)!,
      border: Color.lerp(border, other.border, t)!,
      positive: Color.lerp(positive, other.positive, t)!,
      positiveContainer: Color.lerp(
        positiveContainer,
        other.positiveContainer,
        t,
      )!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningContainer: Color.lerp(
        warningContainer,
        other.warningContainer,
        t,
      )!,
      manual: Color.lerp(manual, other.manual, t)!,
      manualContainer: Color.lerp(manualContainer, other.manualContainer, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      onPositiveContainer: Color.lerp(
        onPositiveContainer,
        other.onPositiveContainer,
        t,
      )!,
      onWarningContainer: Color.lerp(
        onWarningContainer,
        other.onWarningContainer,
        t,
      )!,
      onManualContainer: Color.lerp(
        onManualContainer,
        other.onManualContainer,
        t,
      )!,
    );
  }
}
