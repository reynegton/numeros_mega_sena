import 'package:material_ui/material_ui.dart';

import '../formatters/brl_formatter.dart';

enum BallState { normal, matched, manual, drawn }

/// Circular badge that displays a Mega-Sena number (`01`..`60`).
class NumberBall extends StatelessWidget {
  const NumberBall({
    super.key,
    required this.number,
    this.state = BallState.normal,
    this.size = 36,
  });

  final int number;
  final BallState state;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final (background, foreground, border) = switch (state) {
      BallState.normal => (
          colorScheme.surfaceContainerHighest,
          colorScheme.onSurface,
          colorScheme.outlineVariant,
        ),
      BallState.matched => (
          colorScheme.primary,
          colorScheme.onPrimary,
          colorScheme.primary,
        ),
      BallState.manual => (
          isDark ? const Color(0xFF1F5F8B) : const Color(0xFFD6EAFB),
          isDark ? Colors.white : const Color(0xFF0B3C5D),
          isDark ? const Color(0xFF4B9CD3) : const Color(0xFF1F5F8B),
        ),
      BallState.drawn => (
          isDark ? colorScheme.secondaryContainer : colorScheme.primaryContainer,
          isDark
              ? colorScheme.onSecondaryContainer
              : colorScheme.onPrimaryContainer,
          colorScheme.primary.withValues(alpha: 0.45),
        ),
    };

    final fontSize = (size * 0.39).clamp(11.0, 20.0);

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        shape: BoxShape.circle,
        border: Border.all(color: border, width: 1.2),
      ),
      child: Text(
        BrlFormatter.formatBall(number),
        style: TextStyle(
          color: foreground,
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          height: 1,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
