import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';

/// Estado vazio padronizado com ícone em container circular tonal, título,
/// descrição opcional e ação opcional, centralizado e protegido contra overflow.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    this.icon = Icons.inbox_outlined,
    required this.title,
    this.description,
    this.action,
    this.maxWidth = 420,
    this.scrollable = true,
  });

  /// Ícone exibido dentro do container tonal circular.
  final IconData icon;

  /// Título principal do estado vazio.
  final String title;

  /// Descrição explicativa opcional exibida abaixo do título.
  final String? description;

  /// Botão ou ação opcional exibida na base do estado vazio.
  final Widget? action;

  /// Largura máxima do bloco centralizado. Padrão: `420`.
  final double maxWidth;

  /// Define se o conteúdo é envolvido por [SingleChildScrollView] para
  /// prevenir overflow vertical em janelas baixas. Padrão: `true`.
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final hasDescription =
        description != null && description!.trim().isNotEmpty;

    final content = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.xxl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: colors.subtleSurface,
                shape: BoxShape.circle,
                border: Border.all(color: colors.border),
              ),
              alignment: Alignment.center,
              child: Icon(
                icon,
                size: 28,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (hasDescription) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                description!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.textMuted,
                ),
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: AppSpacing.xl),
              action!,
            ],
          ],
        ),
      ),
    );

    if (!scrollable) {
      return Center(child: content);
    }

    return Center(
      child: SingleChildScrollView(
        child: content,
      ),
    );
  }
}
