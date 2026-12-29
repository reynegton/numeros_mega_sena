import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../formatters/brl_formatter.dart';
import '../theme/app_tokens.dart';

/// Interactive responsive grid for selecting Mega-Sena numbers (`01`..`60`).
class VolanteGrid extends StatelessWidget {
  const VolanteGrid({
    super.key,
    required this.selectedNumbers,
    required this.onChanged,
    this.minSelection = 6,
    this.maxSelection = 20,
    this.showActions = true,
    this.title,
  });

  final Set<int> selectedNumbers;
  final int minSelection;
  final int maxSelection;
  final ValueChanged<List<int>> onChanged;
  final bool showActions;
  final String? title;

  void _toggleNumber(int number) {
    final next = Set<int>.from(selectedNumbers);
    if (next.contains(number)) {
      next.remove(number);
    } else {
      if (next.length >= maxSelection) return;
      next.add(number);
    }
    final sorted = next.toList()..sort();
    onChanged(sorted);
  }

  void _clear() {
    onChanged(const <int>[]);
  }

  void _pickRandom() {
    final random = Random();
    final targetCount = minSelection.clamp(1, min(maxSelection, 60));
    final picked = <int>{};
    while (picked.length < targetCount) {
      picked.add(random.nextInt(60) + 1);
    }
    final sorted = picked.toList()..sort();
    onChanged(sorted);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final limitReached = selectedNumbers.length >= maxSelection;
    final hasMinSelection = selectedNumbers.length >= minSelection;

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
                          ? colors.positiveContainer
                          : colors.subtleSurface,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(
                        color: hasMinSelection
                            ? colors.positive.withValues(alpha: 0.35)
                            : colors.border,
                      ),
                    ),
                    child: Text(
                      '${selectedNumbers.length} / $maxSelection dezenas',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: hasMinSelection
                            ? colors.onPositiveContainer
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
            final columns = maxWidth >= 460 ? 10 : 6;
            final rows = 60 ~/ columns;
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
                          _buildCell(
                            number: row * columns + col + 1,
                            cellSize: cellSize,
                            fontSize: fontSize,
                            limitReached: limitReached,
                          ),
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
  }) {
    final isSelected = selectedNumbers.contains(number);
    return _VolanteCell(
      number: number,
      size: cellSize,
      fontSize: fontSize,
      selected: isSelected,
      enabled: isSelected || !limitReached,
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
    required this.onTap,
  });

  final int number;
  final double size;
  final double fontSize;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final colors = AppColors.of(context);

    final backgroundColor = selected ? colors.positive : colors.card;
    final foregroundColor =
        selected ? colorScheme.onPrimary : colorScheme.onSurface;
    final borderColor = selected ? colors.positive : colors.border;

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
