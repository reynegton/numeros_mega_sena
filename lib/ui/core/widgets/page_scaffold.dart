import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';

/// Container responsivo que centraliza o conteúdo da página respeitando uma
/// largura máxima editorial e margens adaptativas por breakpoint.
class PageContainer extends StatelessWidget {
  const PageContainer({
    super.key,
    required this.child,
    this.maxWidth = 1040,
    this.padding,
  });

  /// Conteúdo principal da página.
  final Widget child;

  /// Largura máxima do conteúdo centralizado. Padrão: `1040`.
  final double maxWidth;

  /// Padding opcional para sobrescrever o espaçamento responsivo padrão.
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final effectivePadding =
            padding ??
            (availableWidth < 600
                ? const EdgeInsets.all(AppSpacing.lg)
                : const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xxl,
                    vertical: AppSpacing.xl,
                  ));

        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: SizedBox(
              width: (constraints.hasBoundedWidth || maxWidth.isFinite)
                  ? double.infinity
                  : null,
              child: Padding(
                padding: effectivePadding,
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Cabeçalho editorial consistente para páginas no desktop e mobile.
///
/// Em larguras confortáveis (`>= 440px`), exibe título e subtítulo à esquerda e
/// ações/trailing à direita. Em larguras estreitas (`< 440px`), quebra o layout
/// verticalmente com [Wrap] para evitar overflow horizontal.
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.actions,
  });

  /// Título principal da página.
  final String title;

  /// Subtítulo contextual opcional abaixo do título.
  final String? subtitle;

  /// Widget único opcional exibido na área de ações à direita.
  final Widget? trailing;

  /// Lista opcional de ações organizadas em [Wrap].
  final List<Widget>? actions;

  static const double _narrowBreakpoint = 440;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final hasSubtitle = subtitle != null && subtitle!.trim().isNotEmpty;
    final trailingWidgets = <Widget>[...?actions, ?trailing];

    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: theme.textTheme.headlineSmall?.copyWith(
            color: theme.colorScheme.onSurface,
          ),
        ),
        if (hasSubtitle) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            subtitle!,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.textMuted,
            ),
          ),
        ],
      ],
    );

    if (trailingWidgets.isEmpty) {
      return SizedBox(
        width: double.infinity,
        child: titleBlock,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final isNarrow = availableWidth < _narrowBreakpoint;

        if (isNarrow) {
          return SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                titleBlock,
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: trailingWidgets,
                ),
              ],
            ),
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: titleBlock),
            const SizedBox(width: AppSpacing.lg),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: availableWidth * 0.55),
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: trailingWidgets,
              ),
            ),
          ],
        );
      },
    );
  }
}
