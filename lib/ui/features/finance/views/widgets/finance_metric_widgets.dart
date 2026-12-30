import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_tokens.dart';

/// Cartão de métrica financeira exibido no resumo da tela Financeiro.
class FinanceMetricCard extends StatelessWidget {
  const FinanceMetricCard({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = AppColors.of(context);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.subtleSurface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.textMuted,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs + 2),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: valueColor ?? colorScheme.onSurface,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Faixa discreta de resumo para contadores de premiação e bilhetes.
class FinanceSummaryStrip extends StatelessWidget {
  const FinanceSummaryStrip({
    super.key,
    required this.senas,
    required this.quinas,
    required this.quadras,
    required this.tickets,
    this.checkedContestsCount,
    this.pendingContestsCount,
    this.showSenaTiers = true,
  });

  final int senas;
  final int quinas;
  final int quadras;
  final int tickets;
  final int? checkedContestsCount;
  final int? pendingContestsCount;
  final bool showSenaTiers;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = AppColors.of(context);

    Widget item(String text) {
      return FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          maxLines: 1,
          style: theme.textTheme.labelMedium?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      );
    }

    final items = showSenaTiers
        ? [
            item('Senas: $senas'),
            item('Quinas: $quinas'),
            item('Quadras: $quadras'),
            item('Bilhetes: $tickets'),
          ]
        : [
            item('Bilhetes: $tickets'),
            item('Concursos conferidos: ${checkedContestsCount ?? 0}'),
            item('Aguardando sorteio: ${pendingContestsCount ?? 0}'),
          ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 2,
      ),
      decoration: BoxDecoration(
        color: colors.subtleSurface,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: colors.border),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 520) {
            return Row(
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.md),
                  Expanded(child: items[i]),
                ],
              ],
            );
          }

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(child: items[0]),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: items[1]),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(child: items[2]),
                  if (items.length > 3) ...[
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: items[3]),
                  ] else
                    const Expanded(child: SizedBox.shrink()),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
