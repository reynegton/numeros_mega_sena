import 'package:material_ui/material_ui.dart';

import '../formatters/brl_formatter.dart';
import '../theme/app_tokens.dart';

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
    final colorScheme = Theme.of(context).colorScheme;
    final colors = AppColors.of(context);

    final (background, foreground, border, shadows) = switch (state) {
      BallState.normal => (
          colors.subtleSurface,
          colorScheme.onSurface,
          colors.border,
          const <BoxShadow>[],
        ),
      BallState.matched => (
          colors.positive,
          colorScheme.onPrimary,
          colors.positive,
          <BoxShadow>[
            BoxShadow(
              color: colors.positive.withValues(alpha: 0.22),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
      BallState.manual => (
          colors.manualContainer,
          colors.onManualContainer,
          colors.manual.withValues(alpha: 0.55),
          const <BoxShadow>[],
        ),
      BallState.drawn => (
          colors.positiveContainer,
          colors.onPositiveContainer,
          colors.positive.withValues(alpha: 0.45),
          const <BoxShadow>[],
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
        border: Border.all(color: border, width: 1),
        boxShadow: shadows.isEmpty ? null : shadows,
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
