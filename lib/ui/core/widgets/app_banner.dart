import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';

/// Tom semântico de exibição do [AppBanner].
enum AppBannerTone { info, success, warning, error }

/// Banner tonal sóbrio com borda hairline sutil, barra de acento lateral de
/// 3px à esquerda, ícone semântico e ação opcional de dispensa.
class AppBanner extends StatelessWidget {
  const AppBanner({
    super.key,
    this.tone = AppBannerTone.info,
    this.message,
    this.child,
    this.icon,
    this.onDismiss,
    this.dismissTooltip = 'Fechar aviso',
  }) : assert(
         message != null || child != null,
         'Informe message ou child para o AppBanner.',
       );

  /// Variante semântica do banner.
  final AppBannerTone tone;

  /// Mensagem textual principal exibida no banner.
  final String? message;

  /// Conteúdo customizado opcional exibido no corpo do banner.
  final Widget? child;

  /// Ícone opcional para sobrescrever o ícone semântico padrão do [tone].
  final IconData? icon;

  /// Callback opcional para exibir o botão de dispensa à direita.
  final VoidCallback? onDismiss;

  /// Tooltip do botão de dispensa quando [onDismiss] é informado.
  final String dismissTooltip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = AppColors.of(context);

    final (background, foreground, accent, defaultIcon) = switch (tone) {
      AppBannerTone.info => (
        colors.manualContainer,
        colors.onManualContainer,
        colors.manual,
        Icons.info_outline,
      ),
      AppBannerTone.success => (
        colors.positiveContainer,
        colors.onPositiveContainer,
        colors.positive,
        Icons.check_circle_outline,
      ),
      AppBannerTone.warning => (
        colors.warningContainer,
        colors.onWarningContainer,
        colors.warning,
        Icons.warning_amber_rounded,
      ),
      AppBannerTone.error => (
        colorScheme.errorContainer,
        colorScheme.onErrorContainer,
        colorScheme.error,
        Icons.error_outline,
      ),
    };

    final hasMessage = message != null && message!.isNotEmpty;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: accent.withValues(alpha: 0.24),
          width: 1,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 3,
              child: ColoredBox(color: accent),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md + 3,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(
                      icon ?? defaultIcon,
                      color: accent,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (hasMessage)
                          Text(
                            message!,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: foreground,
                            ),
                          ),
                        if (hasMessage && child != null)
                          const SizedBox(height: AppSpacing.xs),
                        if (child != null)
                          DefaultTextStyle.merge(
                            style: TextStyle(color: foreground),
                            child: child!,
                          ),
                      ],
                    ),
                  ),
                  if (onDismiss != null) ...[
                    const SizedBox(width: AppSpacing.xs),
                    IconButton(
                      tooltip: dismissTooltip,
                      onPressed: onDismiss,
                      icon: Icon(Icons.close, color: foreground, size: 18),
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      padding: EdgeInsets.zero,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
