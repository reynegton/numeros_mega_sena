import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/ticket.dart';
import '../../../../core/formatters/brl_formatter.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_banner.dart';

/// Lista de jogos adicionados ao bilhete com ação de remoção.
class TicketAddedGamesList extends StatelessWidget {
  const TicketAddedGamesList({
    super.key,
    required this.games,
    required this.gamesError,
    required this.onRemoveGame,
  });

  final List<TicketGame> games;
  final String? gamesError;
  final ValueChanged<int> onRemoveGame;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Jogos do bilhete (${games.length})',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        if (gamesError != null) ...[
          const SizedBox(height: AppSpacing.sm),
          AppBanner(
            tone: AppBannerTone.error,
            message: gamesError!,
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        if (games.isEmpty)
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: colors.subtleSurface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: colors.border),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.receipt_long_outlined,
                  size: 18,
                  color: colors.textMuted,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Nenhum jogo adicionado ainda.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          Column(
            children: [
              for (var i = 0; i < games.length; i++)
                Padding(
                  padding: EdgeInsets.only(
                    bottom: i < games.length - 1 ? AppSpacing.sm : 0,
                  ),
                  child: Material(
                    color: colors.card,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      side: BorderSide(color: colors.border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      dense: true,
                      contentPadding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.xs,
                        AppSpacing.xs,
                        AppSpacing.xs,
                      ),
                      title: Text(
                        BrlFormatter.formatNumbers(games[i].numbers),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      subtitle: Text(
                        [
                          if (games[i].label != null &&
                              games[i].label!.isNotEmpty)
                            games[i].label!,
                          '${games[i].numbers.length} dezenas',
                        ].join(' • '),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.textMuted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        tooltip: 'Remover jogo',
                        onPressed: () => onRemoveGame(i),
                      ),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
