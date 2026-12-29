import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/ticket.dart';
import '../../../../core/formatters/brl_formatter.dart';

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
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              'Jogos do bilhete (${games.length})',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        if (gamesError != null) ...[
          const SizedBox(height: 6),
          Text(
            gamesError!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.error,
            ),
          ),
        ],
        const SizedBox(height: 8),
        if (games.isEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: colorScheme.outlineVariant,
              ),
            ),
            child: Text(
              'Nenhum jogo adicionado ainda.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          )
        else
          Column(
            children: [
              for (var i = 0; i < games.length; i++)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    dense: true,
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
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      tooltip: 'Remover jogo',
                      onPressed: () => onRemoveGame(i),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
