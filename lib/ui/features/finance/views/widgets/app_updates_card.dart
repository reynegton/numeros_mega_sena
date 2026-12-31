import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_banner.dart';
import '../../../settings/view_models/app_update_view_model.dart';

/// Card de verificação, download e instalação de atualizações Android do aplicativo.
class AppUpdatesCard extends StatefulWidget {
  const AppUpdatesCard({super.key, required this.viewModel});

  final AppUpdateViewModel viewModel;

  @override
  State<AppUpdatesCard> createState() => _AppUpdatesCardState();
}

class _AppUpdatesCardState extends State<AppUpdatesCard> {
  void _scheduleLoadRecentReleases() {
    if (!widget.viewModel.isAndroidUpdaterSupported) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(widget.viewModel.loadRecentReleases());
    });
  }

  @override
  void initState() {
    super.initState();
    _scheduleLoadRecentReleases();
  }

  @override
  void didUpdateWidget(covariant AppUpdatesCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel != widget.viewModel) {
      _scheduleLoadRecentReleases();
    }
  }

  String _formatBytesInMb(int bytes) {
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1).replaceAll('.', ',')} MB';
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    return '$day/$month/${local.year}';
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final theme = Theme.of(context);
        final colors = AppColors.of(context);
        final updateResult = viewModel.updateCheckResult;
        final release = updateResult?.latestRelease;
        final hasUpdate = updateResult?.hasUpdate ?? false;
        final isWorking =
            viewModel.isCheckingUpdate || viewModel.isDownloadingUpdate;
        final canDownloadApk =
            viewModel.isAndroidUpdaterSupported &&
            (release?.apkDownloadUrl?.isNotEmpty ?? false);

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Atualizações do aplicativo',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Versão atual: v${viewModel.currentAppVersion}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.textMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.sm,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: isWorking ? null : viewModel.checkForUpdates,
                      icon: const Icon(Icons.system_update_outlined, size: 18),
                      label: const Text('Verificar atualizações'),
                    ),
                  ],
                ),
                if (viewModel.isCheckingUpdate) ...[
                  const SizedBox(height: AppSpacing.md),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: LinearProgressIndicator(
                      minHeight: 6,
                      backgroundColor: colors.subtleSurface,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs + 2),
                  Text(
                    'Verificando atualizações...',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.textMuted,
                    ),
                  ),
                ],
                if (viewModel.isDownloadingUpdate) ...[
                  const SizedBox(height: AppSpacing.md),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: LinearProgressIndicator(
                      value: viewModel.updateDownloadProgress,
                      minHeight: 6,
                      backgroundColor: colors.subtleSurface,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs + 2),
                  Text(
                    viewModel.totalDownloadBytes != null &&
                            viewModel.totalDownloadBytes! > 0
                        ? 'Baixando: ${((viewModel.updateDownloadProgress ?? 0) * 100).round()}% '
                              '(${_formatBytesInMb(viewModel.downloadedBytes)} / '
                              '${_formatBytesInMb(viewModel.totalDownloadBytes!)})'
                        : 'Baixando: ${_formatBytesInMb(viewModel.downloadedBytes)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.textMuted,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
                if (viewModel.updateError != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  AppBanner(
                    tone: AppBannerTone.error,
                    message: viewModel.updateError!,
                  ),
                ],
                if (viewModel.updateMessage != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  AppBanner(
                    tone: viewModel.needsInstallPermission
                        ? AppBannerTone.warning
                        : AppBannerTone.success,
                    message: viewModel.updateMessage!,
                  ),
                ],
                if (hasUpdate && release != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  const Divider(height: 1),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Nova versão disponível: v${release.version}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.positive,
                    ),
                  ),
                  if (release.notes.trim().isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: colors.subtleSurface,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: colors.border),
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 140),
                        child: SingleChildScrollView(
                          child: _ReleaseNotesText(
                            notes: release.notes,
                            textStyle: theme.textTheme.bodySmall,
                            linkColor: theme.colorScheme.primary,
                            onTapUrl: (url) =>
                                unawaited(viewModel.openExternalUrl(url)),
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  if (canDownloadApk)
                    Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.sm,
                      children: [
                        FilledButton.icon(
                          onPressed: isWorking
                              ? null
                              : viewModel.downloadAndInstallUpdate,
                          icon: const Icon(Icons.download_outlined, size: 18),
                          label: const Text('Baixar e instalar atualização'),
                        ),
                      ],
                    )
                  else
                    Text(
                      'Nenhum arquivo APK disponível nesta release.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.textMuted,
                      ),
                    ),
                ],
                if (viewModel.needsInstallPermission) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Para concluir a atualização, conceda permissão de instalação para este app e toque em instalar novamente.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.textMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.sm,
                    children: [
                      OutlinedButton.icon(
                        onPressed: viewModel.openInstallPermissionSettings,
                        icon: const Icon(Icons.settings_outlined, size: 18),
                        label: const Text('Abrir permissões do Android'),
                      ),
                      FilledButton.icon(
                        onPressed: isWorking
                            ? null
                            : viewModel.retryInstallDownloadedApk,
                        icon: const Icon(Icons.install_mobile_outlined, size: 18),
                        label: const Text('Instalar APK baixado'),
                      ),
                    ],
                  ),
                ],
                if (viewModel.recentReleases.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.lg),
                  const Divider(height: 1),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Últimas versões',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  for (var i = 0; i < viewModel.recentReleases.length; i++) ...[
                    if (i > 0) const SizedBox(height: AppSpacing.sm),
                    Builder(
                      builder: (context) {
                        final item = viewModel.recentReleases[i];
                        final isCurrent =
                            item.version == viewModel.currentAppVersion;
                        final notesText = item.notes.trim().isNotEmpty
                            ? item.notes
                            : item.htmlUrl;
                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: colors.subtleSurface,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            border: Border.all(color: colors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    'v${item.version}',
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  if (isCurrent) ...[
                                    const SizedBox(width: AppSpacing.xs),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.xs + 2,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: colors.positive.withValues(
                                          alpha: 0.12,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.pill,
                                        ),
                                      ),
                                      child: Text(
                                        'Atual',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: colors.positive,
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                    ),
                                  ],
                                  const Spacer(),
                                  if (item.publishedAt != null)
                                    Text(
                                      _formatDate(item.publishedAt!),
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: colors.textMuted,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                    ),
                                ],
                              ),
                              if (notesText.isNotEmpty) ...[
                                const SizedBox(height: AppSpacing.xs),
                                _ReleaseNotesText(
                                  notes: notesText,
                                  textStyle: theme.textTheme.bodySmall,
                                  linkColor: theme.colorScheme.primary,
                                  onTapUrl: (url) => unawaited(
                                    viewModel.openExternalUrl(url),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ReleaseNotesText extends StatefulWidget {
  const _ReleaseNotesText({
    required this.notes,
    required this.textStyle,
    required this.linkColor,
    required this.onTapUrl,
  });

  final String notes;
  final TextStyle? textStyle;
  final Color linkColor;
  final ValueChanged<String> onTapUrl;

  @override
  State<_ReleaseNotesText> createState() => _ReleaseNotesTextState();
}

class _ReleaseNotesTextState extends State<_ReleaseNotesText> {
  static final RegExp _tokenRegex = RegExp(
    r'(\*\*[^*]+\*\*|https?://[^\s)\]>]+)',
  );

  final List<TapGestureRecognizer> _recognizers = [];

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }

  String _deduplicateBlocks(String raw) {
    final normalized = raw.replaceAll('\r\n', '\n').trim();
    if (normalized.isEmpty) return '';
    final seen = <String>{};
    final unique = <String>[];
    for (final block in normalized.split(RegExp(r'\n{2,}'))) {
      final trimmed = block.trim();
      if (trimmed.isEmpty) continue;
      if (seen.add(trimmed)) {
        unique.add(trimmed);
      }
    }
    return unique.join('\n\n');
  }

  @override
  Widget build(BuildContext context) {
    _disposeRecognizers();
    final sanitized = _deduplicateBlocks(widget.notes);
    final spans = <InlineSpan>[];
    var cursor = 0;

    for (final match in _tokenRegex.allMatches(sanitized)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: sanitized.substring(cursor, match.start)));
      }
      final token = match.group(0)!;
      if (token.startsWith('**') && token.endsWith('**') && token.length > 4) {
        spans.add(
          TextSpan(
            text: token.substring(2, token.length - 2),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        );
      } else {
        final cleanedUrl = token.replaceFirst(RegExp(r'[.,;:]+$'), '');
        final trailing = token.substring(cleanedUrl.length);
        final recognizer = TapGestureRecognizer()
          ..onTap = () => widget.onTapUrl(cleanedUrl);
        _recognizers.add(recognizer);
        spans.add(
          TextSpan(
            text: cleanedUrl,
            style: TextStyle(
              color: widget.linkColor,
              decoration: TextDecoration.underline,
              decorationColor: widget.linkColor,
            ),
            recognizer: recognizer,
          ),
        );
        if (trailing.isNotEmpty) {
          spans.add(TextSpan(text: trailing));
        }
      }
      cursor = match.end;
    }

    if (cursor < sanitized.length) {
      spans.add(TextSpan(text: sanitized.substring(cursor)));
    }

    return Text.rich(
      TextSpan(style: widget.textStyle, children: spans),
    );
  }
}
