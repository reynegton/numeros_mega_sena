import 'package:material_ui/material_ui.dart';

/// Banner de feedback (erro ou status) para a tela de sorteios.
class DrawsFeedbackBanner extends StatelessWidget {
  const DrawsFeedbackBanner({
    super.key,
    required this.message,
    required this.isError,
    required this.onDismiss,
  });

  final String message;
  final bool isError;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bg = isError
        ? colorScheme.errorContainer
        : colorScheme.secondaryContainer;
    final fg = isError
        ? colorScheme.onErrorContainer
        : colorScheme.onSecondaryContainer;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.check_circle_outline,
            color: fg,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(color: fg),
            ),
          ),
          IconButton(
            tooltip: 'Fechar aviso',
            icon: Icon(Icons.close, color: fg, size: 18),
            onPressed: onDismiss,
          ),
        ],
      ),
    );
  }
}

/// Estado vazio exibido quando não há sorteios salvos ou correspondentes à busca.
class EmptyDrawsState extends StatelessWidget {
  const EmptyDrawsState({
    super.key,
    required this.hasSearch,
    required this.onCreateManual,
  });

  final bool hasSearch;
  final VoidCallback onCreateManual;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    hasSearch ? Icons.search_off : Icons.casino_outlined,
                    size: 48,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    hasSearch
                        ? 'Nenhum concurso encontrado'
                        : 'Nenhum sorteio salvo',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    hasSearch
                        ? 'Tente pesquisar por outro número ou data (dd/MM/aaaa).'
                        : 'Sincronize os resultados oficiais ou cadastre um '
                              'concurso manual provisório.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (!hasSearch) ...[
                    const SizedBox(height: 16),
                    FilledButton.tonalIcon(
                      onPressed: onCreateManual,
                      icon: const Icon(Icons.edit_note),
                      label: const Text('Novo Manual / Provisório'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
