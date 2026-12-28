import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../formatters/brl_formatter.dart';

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
    final colorScheme = theme.colorScheme;
    final limitReached = selectedNumbers.length >= maxSelection;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (title != null || showActions) ...[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (title != null)
                    Text(
                      title!,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  Text(
                    '${selectedNumbers.length} / $maxSelection dezenas',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              if (showActions)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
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
          const SizedBox(height: 12),
        ],
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var number = 1; number <= 60; number++)
              _VolanteCell(
                number: number,
                selected: selectedNumbers.contains(number),
                enabled: selectedNumbers.contains(number) || !limitReached,
                onTap: () => _toggleNumber(number),
              ),
          ],
        ),
      ],
    );
  }
}

class _VolanteCell extends StatelessWidget {
  const _VolanteCell({
    required this.number,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final int number;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final backgroundColor = selected
        ? colorScheme.primary
        : enabled
            ? colorScheme.surfaceContainerLow
            : colorScheme.surfaceContainerLowest;
    final foregroundColor = selected
        ? colorScheme.onPrimary
        : enabled
            ? colorScheme.onSurface
            : colorScheme.onSurface.withValues(alpha: 0.35);
    final borderColor = selected
        ? colorScheme.primary
        : enabled
            ? colorScheme.outlineVariant
            : colorScheme.outlineVariant.withValues(alpha: 0.35);

    return Material(
      color: backgroundColor,
      shape: CircleBorder(side: BorderSide(color: borderColor, width: 1.2)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Center(
            child: Text(
              BrlFormatter.formatBall(number),
              style: TextStyle(
                color: foregroundColor,
                fontWeight: FontWeight.w700,
                fontSize: 13,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
