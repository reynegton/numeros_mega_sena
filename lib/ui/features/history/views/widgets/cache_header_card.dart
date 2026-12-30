import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/lottery_game_type.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/lottery_selector.dart';

/// Card de cabeçalho exibindo o status do cache histórico local e ação de sincronização.
class CacheHeaderCard extends StatelessWidget {
  const CacheHeaderCard({
    super.key,
    this.gameType = LotteryGameType.megaSena,
    required this.historyCount,
    required this.isSyncing,
    required this.onSync,
  });

  final LotteryGameType gameType;
  final int historyCount;
  final bool isSyncing;
  final VoidCallback onSync;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = AppColors.of(context);
    final spec = gameType.spec;
    final accent = colors.accentFor(gameType);
    final hasCache = historyCount > 0;
    final supportsCompact = spec.supportsCompactHistory;

    final iconBadge = Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: hasCache ? accent.container : colors.subtleSurface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: hasCache
              ? accent.foreground.withValues(alpha: 0.28)
              : colors.border,
        ),
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.storage_outlined,
        size: 20,
        color: hasCache ? accent.onContainer : colors.textMuted,
      ),
    );

    final statusText = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Cache histórico local',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurface,
              ),
            ),
            LotteryModalityBadge(gameType: gameType, useFullName: true),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          '$historyCount concurso(s) disponíveis offline',
          style: theme.textTheme.bodySmall?.copyWith(
            color: colors.textMuted,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        if (!supportsCompact) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Cache local incremental: o histórico de ${spec.displayName} cresce conforme sincronizações e consultas realizadas.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.textMuted,
            ),
          ),
        ],
      ],
    );

    final syncButton = FilledButton.tonalIcon(
      onPressed: isSyncing ? null : onSync,
      icon: isSyncing
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.sync, size: 18),
      label: Text(
        isSyncing ? 'Sincronizando...' : 'Sincronizar histórico completo',
      ),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final maxWidth = constraints.hasBoundedWidth
                ? constraints.maxWidth
                : MediaQuery.sizeOf(context).width;
            final isWide = maxWidth >= 520;

            if (!supportsCompact || isWide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  iconBadge,
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: statusText),
                  if (supportsCompact) ...[
                    const SizedBox(width: AppSpacing.lg),
                    syncButton,
                  ],
                ],
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    iconBadge,
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: statusText),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Align(
                  alignment: Alignment.centerRight,
                  child: syncButton,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
