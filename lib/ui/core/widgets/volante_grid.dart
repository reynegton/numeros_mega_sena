import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/lottery_game_type.dart';
import '../formatters/brl_formatter.dart';
import '../theme/app_tokens.dart';

/// Interactive responsive grid for selecting lottery numbers according to
/// [gameType] rules (`01`..`60` on Mega-Sena, `00`..`99` on Lotomania, etc.).
class VolanteGrid extends StatelessWidget {
  const VolanteGrid({
    super.key,
    required this.selectedNumbers,
    required this.onChanged,
    this.gameType = LotteryGameType.megaSena,
    this.minSelection,
    this.maxSelection,
    this.showActions = true,
    this.title,
  });

  final Set<int> selectedNumbers;
  final LotteryGameType gameType;
  final int? minSelection;
  final int? maxSelection;
  final ValueChanged<List<int>> onChanged;
  final bool showActions;
  final String? title;

  int get _effectiveMinSelection => minSelection ?? gameType.spec.minBetNumbers;
  int get _effectiveMaxSelection => maxSelection ?? gameType.spec.maxBetNumbers;

  void _toggleNumber(int number) {
    final effectiveMax = _effectiveMaxSelection;
    final next = Set<int>.from(selectedNumbers);
    if (next.contains(number)) {
      next.remove(number);
    } else {
      if (next.length >= effectiveMax) return;
      next.add(number);
    }
    final sorted = next.toList()..sort();
    onChanged(sorted);
  }

  void _clear() {
    onChanged(const <int>[]);
  }

  void _pickRandom() {
    final spec = gameType.spec;
    final totalBalls = spec.maxBall - spec.minBall + 1;
    final effectiveMin = _effectiveMinSelection;
    final effectiveMax = _effectiveMaxSelection;
    final targetCount = max(
      1,
      min(effectiveMin, min(effectiveMax, totalBalls)),
    );
    final random = Random();
    final pool = List<int>.generate(totalBalls, (index) => spec.minBall + index)
      ..shuffle(random);
    final sorted = pool.take(targetCount).toList()..sort();
    onChanged(sorted);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final accent = colors.accentFor(gameType);
    final spec = gameType.spec;
    final effectiveMin = _effectiveMinSelection;
    final effectiveMax = _effectiveMaxSelection;
    final limitReached = selectedNumbers.length >= effectiveMax;
    final hasMinSelection = selectedNumbers.length >= effectiveMin;
    final totalBalls = spec.maxBall - spec.minBall + 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (title != null || showActions) ...[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (title != null) ...[
                    Text(
                      title!,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                  ],
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: hasMinSelection
                          ? accent.container
                          : colors.subtleSurface,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(
                        color: hasMinSelection
                            ? accent.foreground.withValues(alpha: 0.35)
                            : colors.border,
                      ),
                    ),
                    child: Text(
                      '${selectedNumbers.length} / $effectiveMax dezenas',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: hasMinSelection
                            ? accent.onContainer
                            : colors.textMuted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
              if (showActions)
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    OutlinedButton.icon(
                      onPressed: selectedNumbers.isEmpty ? null : _clear,
                      icon: const Icon(Icons.clear_all, size: 18),
                      label: const Text('Limpar'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: _pickRandom,
                      icon: const Icon(Icons.casino_outlined, size: 18),
                      label: const Text('Surpresinha'),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        LayoutBuilder(
          builder: (context, constraints) {
            final maxWidth = constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : 460.0;
            final columns = maxWidth >= 460
                ? spec.gridColumnsDesktop
                : spec.gridColumnsMobile;
            final rows = (totalBalls + columns - 1) ~/ columns;
            const spacing = 6.0;
            final rawCellSize =
                (maxWidth - spacing * (columns - 1)) / columns;
            final cellSize = min(44.0, max(0.0, rawCellSize));
            final fontSize = (cellSize * 0.34).clamp(11.0, 14.0);

            return Align(
              alignment: Alignment.center,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var row = 0; row < rows; row++) ...[
                    if (row > 0) const SizedBox(height: spacing),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var col = 0; col < columns; col++) ...[
                          if (col > 0) const SizedBox(width: spacing),
                          if (spec.minBall + row * columns + col <= spec.maxBall)
                            _buildCell(
                              number: spec.minBall + row * columns + col,
                              cellSize: cellSize,
                              fontSize: fontSize,
                              limitReached: limitReached,
                              accent: accent,
                            )
                          else
                            SizedBox(width: cellSize, height: cellSize),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildCell({
    required int number,
    required double cellSize,
    required double fontSize,
    required bool limitReached,
    required LotteryAccentColors accent,
  }) {
    final isSelected = selectedNumbers.contains(number);
    return _VolanteCell(
      number: number,
      size: cellSize,
      fontSize: fontSize,
      selected: isSelected,
      enabled: isSelected || !limitReached,
      accent: accent,
      isMegaSena: gameType == LotteryGameType.megaSena,
      onTap: () => _toggleNumber(number),
    );
  }
}

class _VolanteCell extends StatelessWidget {
  const _VolanteCell({
    required this.number,
    required this.size,
    required this.fontSize,
    required this.selected,
    required this.enabled,
    required this.accent,
    required this.isMegaSena,
    required this.onTap,
  });

  final int number;
  final double size;
  final double fontSize;
  final bool selected;
  final bool enabled;
  final LotteryAccentColors accent;
  final bool isMegaSena;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final colors = AppColors.of(context);

    final backgroundColor = selected ? accent.foreground : colors.card;
    final foregroundColor = selected
        ? (isMegaSena
              ? colorScheme.onPrimary
              : (ThemeData.estimateBrightnessForColor(accent.foreground) ==
                        Brightness.dark
                    ? Colors.white
                    : const Color(0xFF111815)))
        : colorScheme.onSurface;
    final borderColor = selected ? accent.foreground : colors.border;

    return AnimatedOpacity(
      opacity: (selected || enabled) ? 1.0 : 0.42,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: backgroundColor,
          shape: BoxShape.circle,
          border: Border.all(color: borderColor, width: 1.2),
        ),
        child: Material(
          type: MaterialType.transparency,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onTap : null,
            customBorder: const CircleBorder(),
            child: Center(
              child: Text(
                BrlFormatter.formatBall(number),
                style: TextStyle(
                  color: foregroundColor,
                  fontWeight: FontWeight.w700,
                  fontSize: fontSize,
                  height: 1,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
