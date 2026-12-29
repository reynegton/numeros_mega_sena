import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/app_banner.dart';
import '../../../../core/widgets/app_empty_state.dart';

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
    return AppBanner(
      tone: isError ? AppBannerTone.error : AppBannerTone.success,
      message: message,
      onDismiss: onDismiss,
      dismissTooltip: 'Fechar aviso',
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
    return AppEmptyState(
      icon: hasSearch ? Icons.search_off : Icons.casino_outlined,
      title: hasSearch
          ? 'Nenhum concurso encontrado'
          : 'Nenhum sorteio salvo',
      description: hasSearch
          ? 'Tente pesquisar por outro número ou data (dd/MM/aaaa).'
          : 'Sincronize os resultados oficiais ou cadastre um '
                'concurso manual provisório.',
      action: hasSearch
          ? null
          : FilledButton.tonalIcon(
              onPressed: onCreateManual,
              icon: const Icon(Icons.edit_note, size: 18),
              label: const Text('Novo Manual / Provisório'),
            ),
    );
  }
}
